import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

final settingsProvider =
    NotifierProvider.autoDispose<SettingsController, SettingsState>(
        SettingsController.new);

final appVersionProvider = FutureProvider<String>((ref) async {
  final info = await PackageInfo.fromPlatform();
  return '${info.version}+${info.buildNumber}';
});

/// What the Settings screen shows. The reciter, theme and language have their
/// own providers, because the rest of the app needs them too.
@immutable
class SettingsState {
  const SettingsState({
    required this.autoPlay,
    required this.keepScreenAwake,
    required this.translationId,
    required this.notificationsEnabled,
    required this.notificationTime,
    required this.progressTrackingMode,
  });

  final bool autoPlay;
  final bool keepScreenAwake;
  final String translationId;
  final bool notificationsEnabled;
  final TimeOfDay notificationTime;
  final String progressTrackingMode;

  SettingsState copyWith({
    bool? autoPlay,
    bool? keepScreenAwake,
    String? translationId,
    bool? notificationsEnabled,
    TimeOfDay? notificationTime,
    String? progressTrackingMode,
  }) {
    return SettingsState(
      autoPlay: autoPlay ?? this.autoPlay,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      translationId: translationId ?? this.translationId,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      notificationTime: notificationTime ?? this.notificationTime,
      progressTrackingMode: progressTrackingMode ?? this.progressTrackingMode,
    );
  }
}

class SettingsController extends Notifier<SettingsState> {
  late SettingsRepository _settings;
  final _notifications = getIt<NotificationService>();

  @override
  SettingsState build() {
    _settings = ref.watch(settingsRepositoryProvider);
    return SettingsState(
      autoPlay: _settings.autoPlay,
      keepScreenAwake: _settings.keepScreenAwake,
      translationId: _settings.translationId,
      notificationsEnabled: _settings.notificationsEnabled,
      notificationTime: _settings.notificationTime,
      progressTrackingMode: _settings.progressTrackingMode,
    );
  }

  Future<void> setAutoPlay(bool value) async {
    AnalyticsService.trackSettingsChanged('autoplay', state.autoPlay, value);
    state = state.copyWith(autoPlay: value);
    await _settings.setAutoPlay(value);
  }

  Future<void> setKeepScreenAwake(bool value) async {
    AnalyticsService.trackSettingsChanged(
        'keep_screen_awake', state.keepScreenAwake, value);
    state = state.copyWith(keepScreenAwake: value);
    await _settings.setKeepScreenAwake(value);

    try {
      await WakelockPlus.toggle(enable: value);
    } catch (e) {
      debugPrint('Failed to set wakelock: $e');
    }
  }

  Future<void> setTranslationId(String id) async {
    AnalyticsService.trackSettingsChanged(
        'translation_id', state.translationId, id);
    state = state.copyWith(translationId: id);
    await _settings.setTranslationId(id);
  }

  Future<void> setNotifications({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    state = state.copyWith(
      notificationsEnabled: enabled,
      notificationTime: time,
    );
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
    AnalyticsService.trackSettingsChanged(
        'progress_tracking_mode', state.progressTrackingMode, mode);
    state = state.copyWith(progressTrackingMode: mode);
    await _settings.setProgressTrackingMode(mode);
  }

  /// Trigger an immediate test notification for the user.
  Future<void> testNotification() => _notifications.showTestNotification();
}
