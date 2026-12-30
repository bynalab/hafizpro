import 'package:flutter/material.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class SettingsController extends ChangeNotifier {
  final SettingsRepository _settings;
  final ThemeController _theme;
  final NotificationService _notifications;

  SettingsController(
    this._settings, {
    ThemeController? theme,
    NotificationService? notifications,
  })  : _theme = theme ?? getIt<ThemeController>(),
        _notifications = notifications ?? getIt<NotificationService>();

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
    // Everything before the first `await` is ready for the first frame.
    autoPlay = _settings.autoPlay;
    keepScreenAwake = _settings.keepScreenAwake;
    reciter = _settings.reciterId;
    translationId = _settings.translationId;
    themeMode = ThemeMode.values.byName(_theme.mode);

    notificationsEnabled = _settings.notificationsEnabled;
    notificationTime = _settings.notificationTime;
    progressTrackingMode = _settings.progressTrackingMode;

    if (keepScreenAwake) {
      try {
        await WakelockPlus.enable();
      } catch (e) {
        debugPrint('Failed to enable Wakelock: $e');
      }
    }

    final packageInfo = await PackageInfo.fromPlatform();
    if (_disposed) return;

    appVersion = '${packageInfo.version}+${packageInfo.buildNumber}';
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> setAutoPlay(bool value) async {
    final oldValue = autoPlay;
    autoPlay = value;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('autoplay', oldValue, value);
    await _settings.setAutoPlay(value);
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
    await _settings.setKeepScreenAwake(value);
  }

  Future<void> setReciter(String identifier) async {
    final oldValue = reciter;
    reciter = identifier;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('reciter', oldValue, identifier);
    await _settings.setReciterId(identifier);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final oldValue = themeMode;
    themeMode = mode;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('theme', oldValue.name, mode.name);
    await _theme.setMode(mode.name);
  }

  Future<void> setTranslationId(String id) async {
    final oldValue = translationId;
    translationId = id;
    notifyListeners();

    AnalyticsService.trackSettingsChanged('translation_id', oldValue, id);
    await _settings.setTranslationId(id);
  }

  Future<void> setNotifications({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    notificationsEnabled = enabled;
    notificationTime = time;
    notifyListeners();

    await _settings.setNotifications(enabled: enabled, time: time);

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
    await _settings.setProgressTrackingMode(mode);
  }

  /// Trigger an immediate test notification for the user.
  Future<void> testNotification() async {
    await _notifications.showTestNotification();
  }
}
