import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/language_controller.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/settings_controller.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

void main() {
  late IStorageService storage;
  late MockNotificationService notifications;

  setUpAll(() => registerFallbackValue(TimeOfDay.now()));

  setUp(() async {
    await setupTestStorage();
    storage = await openTestStorage();
    notifications = MockNotificationService();
    GetIt.instance
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<NotificationService>(notifications);
  });

  tearDown(GetIt.instance.reset);

  /// The app after it was closed and opened again.
  ProviderContainer openApp() {
    final app = ProviderContainer();
    addTearDown(app.dispose);
    app.listen(settingsProvider, (_, __) {});
    return app;
  }

  test('the theme follows the phone until one is chosen, then is kept',
      () async {
    final app = openApp();
    expect(app.read(themeProvider), ThemeMode.system);

    await app.read(themeProvider.notifier).choose(ThemeMode.dark);

    expect(app.read(themeProvider), ThemeMode.dark);
    expect(openApp().read(themeProvider), ThemeMode.dark);
  });

  test('the language is English until one is chosen, then is kept', () async {
    final app = openApp();
    expect(app.read(languageProvider), const Locale('en'));

    await app.read(languageProvider.notifier).choose('ar');

    expect(app.read(languageProvider), const Locale('ar'));
    expect(openApp().read(languageProvider), const Locale('ar'));
  });

  test('a language the app does not have falls back to English', () async {
    await storage.setString('language', 'xx');

    expect(openApp().read(languageProvider), const Locale('en'));
  });

  test('each setting changes at once and is kept', () async {
    final app = openApp();
    final settings = app.read(settingsProvider.notifier);

    await settings.setAutoPlay(false);
    await settings.setKeepScreenAwake(true);
    await settings.setTranslationId('de_test');
    await settings.setProgressTrackingMode('manual');

    for (final state in [
      app.read(settingsProvider),
      openApp().read(settingsProvider),
    ]) {
      expect(state.autoPlay, isFalse);
      expect(state.keepScreenAwake, isTrue);
      expect(state.translationId, 'de_test');
      expect(state.progressTrackingMode, 'manual');
    }
  });

  test('changing the daily notification schedules or cancels it', () async {
    const time = TimeOfDay(hour: 20, minute: 30);
    when(() => notifications.scheduleDailyMotivation(any()))
        .thenAnswer((_) async {});
    when(() => notifications.cancelDailyMotivation()).thenAnswer((_) async {});
    final app = openApp();
    final settings = app.read(settingsProvider.notifier);

    await settings.setNotifications(enabled: true, time: time);
    verify(() => notifications.scheduleDailyMotivation(time)).called(1);

    await settings.setNotifications(enabled: false, time: time);
    verify(() => notifications.cancelDailyMotivation()).called(1);
    expect(app.read(settingsProvider).notificationsEnabled, isFalse);
    expect(app.read(settingsProvider).notificationTime, time);
  });
}
