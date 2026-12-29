import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

import '../../test_helper.dart';

void main() {
  late IStorageService storage;
  late SettingsRepository settings;

  setUp(() async {
    await setupTestStorage();
    storage = await openTestStorage();
    settings = SettingsRepository(storage);
  });

  test('starts with the defaults', () {
    expect(settings.autoPlay, isTrue);
    expect(settings.reciterId, 'ar.alafasy');
    expect(settings.keepScreenAwake, isFalse);
    expect(settings.languageCode, isNull);
    expect(settings.translationId, 'en_khattab');
    expect(settings.progressTrackingMode, 'smart');
    expect(settings.notificationsEnabled, isTrue);
    expect(settings.notificationTime, const TimeOfDay(hour: 9, minute: 0));
    expect(settings.reciterPromptShown, isFalse);
  });

  test('reads settings saved by earlier versions', () async {
    await storage.setString('language', 'ar');
    await storage.setString('translation_id', 'fr_test');
    await storage.setBool('keep_screen_awake', true);
    await storage.setString('notifications_enabled', 'false');
    await storage.setString('notification_time', '18:5');
    await storage.setString('whatsapp_reciter_prompt_shown', 'true');

    expect(settings.languageCode, 'ar');
    expect(settings.translationId, 'fr_test');
    expect(settings.keepScreenAwake, isTrue);
    expect(settings.notificationsEnabled, isFalse);
    expect(settings.notificationTime, const TimeOfDay(hour: 18, minute: 5));
    expect(settings.reciterPromptShown, isTrue);
  });

  test('saves changes', () async {
    await settings.setAutoPlay(false);
    await settings.setReciterId('ar.husary');
    await settings.setKeepScreenAwake(true);
    await settings.setLanguageCode('tr');
    await settings.setTranslationId('de_test');
    await settings.setProgressTrackingMode('manual');
    await settings.setNotifications(
      enabled: false,
      time: const TimeOfDay(hour: 20, minute: 30),
    );
    await settings.setReciterPromptShown();

    expect(settings.autoPlay, isFalse);
    expect(settings.reciterId, 'ar.husary');
    expect(settings.keepScreenAwake, isTrue);
    expect(settings.languageCode, 'tr');
    expect(settings.translationId, 'de_test');
    expect(settings.progressTrackingMode, 'manual');
    expect(settings.notificationsEnabled, isFalse);
    expect(settings.notificationTime, const TimeOfDay(hour: 20, minute: 30));
    expect(settings.reciterPromptShown, isTrue);
  });

  test('an unreadable notification time falls back to 9:00', () async {
    for (final saved in ['', '9', 'x:y', '1:2:3']) {
      await storage.setString('notification_time', saved);
      expect(settings.notificationTime, const TimeOfDay(hour: 9, minute: 0));
    }
  });
}
