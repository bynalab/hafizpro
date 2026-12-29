import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(getIt<IStorageService>()),
);

/// What people pick in Settings.
///
/// How verses look (font, layout) is in `ReadingPreferences`, and the theme is
/// in `ThemeController`.
class SettingsRepository {
  const SettingsRepository(this._storage);

  final IStorageService _storage;

  static const _keepScreenAwakeKey = 'keep_screen_awake';
  static const _languageKey = 'language';
  static const _translationKey = 'translation_id';
  static const _notificationsKey = 'notifications_enabled';
  static const _notificationTimeKey = 'notification_time';
  static const _reciterPromptKey = 'whatsapp_reciter_prompt_shown';

  bool get autoPlay => _storage.checkAutoPlay();

  Future<void> setAutoPlay(bool value) => _storage.setAutoPlay(value);

  String get reciterId => _storage.getReciterId();

  Future<void> setReciterId(String id) => _storage.setReciterId(id);

  bool get keepScreenAwake => _storage.getBool(_keepScreenAwakeKey) ?? false;

  Future<void> setKeepScreenAwake(bool value) =>
      _storage.setBool(_keepScreenAwakeKey, value);

  /// Null until someone picks a language.
  String? get languageCode => _storage.getString(_languageKey);

  Future<void> setLanguageCode(String code) =>
      _storage.setString(_languageKey, code);

  String get translationId =>
      _storage.getString(_translationKey) ?? 'en_khattab';

  Future<void> setTranslationId(String id) =>
      _storage.setString(_translationKey, id);

  /// `smart`, `manual` or `off`.
  String get progressTrackingMode => _storage.getProgressTrackingMode();

  Future<void> setProgressTrackingMode(String mode) =>
      _storage.setProgressTrackingMode(mode);

  bool get notificationsEnabled =>
      (_storage.getString(_notificationsKey) ?? 'true') == 'true';

  /// 9:00 unless changed.
  TimeOfDay get notificationTime {
    final parts = (_storage.getString(_notificationTimeKey) ?? '').split(':');
    final hour = int.tryParse(parts.first);
    final minute = int.tryParse(parts.last);
    if (parts.length != 2 || hour == null || minute == null) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> setNotifications({
    required bool enabled,
    required TimeOfDay time,
  }) async {
    await _storage.setString(_notificationsKey, '$enabled');
    await _storage.setString(
        _notificationTimeKey, '${time.hour}:${time.minute}');
  }

  /// Whether the WhatsApp group was suggested after changing the reciter.
  bool get reciterPromptShown =>
      _storage.getString(_reciterPromptKey) == 'true';

  Future<void> setReciterPromptShown() =>
      _storage.setString(_reciterPromptKey, 'true');
}
