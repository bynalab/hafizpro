import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_list_page.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/routes/app_links.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

void main() {
  late MockIStorageService storage;
  late MockQuranRepository quran;
  late MockNotificationService notifications;
  late AudioPlayer audioPlayer;
  late AppRouter router;

  setUp(() {
    setupTestLocator();
    final getIt = GetIt.instance;

    storage = getIt<IStorageService>() as MockIStorageService;
    when(() => storage.getString(any())).thenReturn(null);
    when(() => storage.getString(OnboardingScreen.completedKey))
        .thenReturn('true');
    when(() => storage.getBool(any())).thenReturn(true);
    when(() => storage.getInt(any())).thenReturn(null);
    when(() => storage.getThemeMode()).thenReturn('system');
    when(() => storage.getLastRead()).thenReturn(null);
    when(() => storage.getBookmarks()).thenReturn([]);
    when(() => storage.getProgressTrackingMode()).thenReturn('off');

    // Readers stay on their loading state: these tests only cover navigation.
    quran = MockQuranRepository();
    when(() => quran.getSurah(any()))
        .thenAnswer((_) => Completer<Surah>().future);
    when(() => quran.getSurahs(any()))
        .thenAnswer((_) => Completer<List<Surah>>().future);

    audioPlayer = AudioPlayer();
    final audio = getIt<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(audioPlayer);

    notifications = getIt<NotificationService>() as MockNotificationService;
    when(() => notifications.takeLaunchAdhkarId()).thenReturn(null);

    getIt.registerSingleton<ThemeController>(ThemeController());
    router = AppRouter(navigatorKey: appNavigatorKey);
  });

  tearDown(() async {
    await audioPlayer.dispose();
    tearDownTestLocator();
  });

  Future<void> settle(WidgetTester tester) async {
    // Loader animations repeat forever, so pumpAndSettle would time out.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  /// Starts the app, at [link] if it was opened by one.
  Future<void> startApp(WidgetTester tester, {String link = '/'}) async {
    tester.platformDispatcher.defaultRouteNameTestValue = link;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router.config(
            navigatorObservers: () => [AutoRouteObserver()],
            includePrefixMatches: true,
            deepLinkBuilder: openAppLink,
            rebuildStackOnDeepLink: true,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// What the phone sends when a link is tapped while the app is running.
  Future<void> tapLink(WidgetTester tester, String link) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': link, 'state': null}),
      ),
      (_) {},
    );
    await settle(tester);
  }

  List<String> openPages() => [for (final page in router.stack) page.name!];

  const surahLink = 'https://app.hafizpro.com/surah/2?ayah=5';

  // Android starts the app with the path; iPhones send the whole link.
  for (final link in ['/surah/2?ayah=5', surahLink]) {
    testWidgets('$link starts the app at the verse, back goes home',
        (tester) async {
      await startApp(tester, link: link);
      await settle(tester);

      final reader = tester.widget<QuranView>(find.byType(QuranView));
      expect(reader.surah.number, 2);
      expect(reader.initialAyahNumber, 5);

      // Past the splash screen's timer, which would replace the reader.
      await tester.pump(const Duration(seconds: 4));
      expect(openPages(), [MainMenuRoute.name, QuranReaderRoute.name]);

      await router.maybePop();
      await settle(tester);
      expect(openPages(), [MainMenuRoute.name]);
    });
  }

  testWidgets('a link that arrives during the splash screen opens',
      (tester) async {
    await startApp(tester);
    expect(openPages(), [SplashRoute.name]);

    await tapLink(tester, surahLink);
    await tester.pump(const Duration(seconds: 4));

    expect(openPages(), [MainMenuRoute.name, QuranReaderRoute.name]);
    expect(find.byType(QuranView), findsOneWidget);
  });

  testWidgets('a link opens over home while the app is running',
      (tester) async {
    await startApp(tester);
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(openPages(), [MainMenuRoute.name]);

    await tapLink(tester, 'https://app.hafizpro.com/juz/30?surah=114&ayah=2');

    final reader = tester.widget<JuzQuranView>(find.byType(JuzQuranView));
    expect(reader.juz.number, 30);
    expect(reader.initialSurahNumber, 114);
    expect(reader.initialAyahNumber, 2);
    expect(openPages(), [MainMenuRoute.name, JuzReaderRoute.name]);

    // A second link replaces the first instead of piling up.
    await tapLink(tester, surahLink);
    expect(openPages(), [MainMenuRoute.name, QuranReaderRoute.name]);
    expect(tester.widget<QuranView>(find.byType(QuranView)).surah.number, 2);

    // Home starts a timer for the downloads prompt.
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('an adhkar reminder starts the app at its adhkar, back goes home',
      (tester) async {
    final launch = [AdhkarService.idMorningEvening];
    when(() => notifications.takeLaunchAdhkarId())
        .thenAnswer((_) => launch.isEmpty ? null : launch.removeLast());

    await startApp(tester);
    await settle(tester);
    await tester.pump(const Duration(seconds: 4));

    final page = tester.widget<AdhkarListPage>(find.byType(AdhkarListPage));
    expect(page.adhkarId, AdhkarService.idMorningEvening);
    expect(openPages(), [MainMenuRoute.name, AdhkarListRoute.name]);

    await router.maybePop();
    await settle(tester);
    expect(openPages(), [MainMenuRoute.name]);
  });

  testWidgets('a link does not skip onboarding', (tester) async {
    when(() => storage.getString(OnboardingScreen.completedKey))
        .thenReturn(null);

    await startApp(tester, link: surahLink);
    expect(openPages(), [SplashRoute.name]);

    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(openPages(), [OnboardingRoute.name]);
  });

  testWidgets('an unknown link starts the app normally', (tester) async {
    await startApp(tester, link: 'https://app.hafizpro.com/surah/2/nope');
    expect(openPages(), [SplashRoute.name]);

    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(openPages(), [MainMenuRoute.name]);
  });
}
