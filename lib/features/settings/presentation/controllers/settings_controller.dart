import 'package:flutter/material.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class SettingsController extends ChangeNotifier {
  final IStorageService _storage;
  final ThemeController _theme;
  final NotificationService _notifications;

  SettingsController({
    IStorageService? storage,
    ThemeController? theme,
    NotificationService? notifications,
  })  : _storage = storage ?? getIt<IStorageService>(),
        _theme = theme ?? getIt<ThemeController>(),
        _notifications = notifications ?? getIt<NotificationService>();

  bool isLoading = true;

  bool autoPlay = true;
  bool keepScreenAwake = false;
  String? reciter;
  String translationId = 'en_khattab';
  late ThemeMode themeMode;

  bool notificationsEnabled = true;
  TimeOfDay notificationTime = const TimeOfDay(hour: 9, minute: 0);
  String progressTrackingMode = 'smart';
  String appVersion = '';

  Future<void> load() async {
    try {
      autoPlay = _storage.checkAutoPlay();
      keepScreenAwake = _storage.getBool('keep_screen_awake') ?? false;
      if (keepScreenAwake) {
        try {
          await WakelockPlus.enable();
        } catch (e) {
          debugPrint('Failed to enable Wakelock: $e');
        }
      }
      reciter = _storage.getReciterId();
      translationId = _storage.getString('translation_id') ?? 'en_khattab';
      themeMode = ThemeMode.values.byName(_theme.mode);

      final rawEnabled = _storage.getString('notifications_enabled');
      if (rawEnabled == null) {
        // No stored value – default to enabled and persist it.
        notificationsEnabled = true;
        await _storage.setString('notifications_enabled', 'true');
      } else {
        notificationsEnabled = rawEnabled == 'true';
      }

      final rawTime = _storage.getString('notification_time');
      if (rawTime == null) {
        // No stored time – default to 9:00 AM and persist it.
        notificationTime = const TimeOfDay(hour: 9, minute: 0);
        await _storage.setString('notification_time', '9:0');
      } else if (rawTime.contains(':')) {
        final parts = rawTime.split(':');
        if (parts.length == 2) {
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            notificationTime = TimeOfDay(hour: h, minute: m);
          }
        }
      }

      progressTrackingMode = _storage.getProgressTrackingMode();

      final packageInfo = await PackageInfo.fromPlatform();
      appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setAutoPlay(bool value) async {
    final oldValue = autoPlay;
    autoPlay = value;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('autoplay', oldValue, value);
    await _storage.setAutoPlay(value);
  }

  Future<void> setKeepScreenAwake(bool value) async {
    final oldValue = keepScreenAwake;
    keepScreenAwake = value;
    notifyListeners();

    try {
      if (value) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (e) {
      debugPrint('Failed to set wakelock: $e');
    }

    AnalyticsService.trackSettingsChanged('keep_screen_awake', oldValue, value);
    await _storage.setBool('keep_screen_awake', value);
  }

  Future<void> setReciter(String identifier) async {
    final oldValue = reciter;
    reciter = identifier;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('reciter', oldValue, identifier);
    await _storage.setReciterId(identifier);
  }

  Future<void> setTranslationId(String id) async {
    final oldValue = translationId;
    translationId = id;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('translation_id', oldValue, id);
    await _storage.setString('translation_id', id);
  }

  Future<void> setNotifications({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    notificationsEnabled = enabled;
    notificationTime = time;
    notifyListeners();

    await _storage.setString('notifications_enabled', enabled.toString());
    await _storage.setString(
      'notification_time',
      '${time.hour}:${time.minute}',
    );

    try {
      if (enabled) {
        await _notifications.scheduleDailyMotivation(time);
      } else {
        await _notifications.cancelDailyMotivation();
      }
    } catch (_) {
      // Keep settings saved even if scheduling fails.
    }
  }

  Future<void> setProgressTrackingMode(String mode) async {
    final oldValue = progressTrackingMode;
    progressTrackingMode = mode;
    notifyListeners();

    AnalyticsService.trackSettingsChanged(
        'progress_tracking_mode', oldValue, mode);
    await _storage.setProgressTrackingMode(mode);
  }

  /// Trigger an immediate test notification for the user.
  Future<void> testNotification() async {
    await _notifications.showTestNotification();
  }
}
