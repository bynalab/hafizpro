import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_detail_page.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_list_page.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/features/bookmark/presentation/screens/bookmarks_page.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reading_preferences_sheet.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_by_juz.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/features/home/presentation/screens/main_menu.dart';
import 'package:hafiz_test/features/home/presentation/widgets/bottom_pill_nav.dart';
import 'package:hafiz_test/features/home/presentation/widgets/continue_last_test_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/now_playing_bar.dart';
import 'package:hafiz_test/features/home/presentation/widgets/pill_nav_item.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/shared/widgets/juz_card.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/recitation_verification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/surah_source.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_by_surah.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/features/settings/presentation/screens/settings_screen.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

class MockSurahSource extends Mock implements SurahSource {}

void main() {
  late AudioPlayer audioPlayer;
  late MockQuranRepository quran;
  late MockNotificationService notifications;
  late AppRouter router;

  setUp(() {
    setupTestLocator();
    final getIt = GetIt.instance;

    final storage = getIt<IStorageService>() as MockIStorageService;
    when(() => storage.getString(any())).thenReturn(null);
    when(() => storage.getString(OnboardingScreen.completedKey))
        .thenReturn('true');
    when(() => storage.getBool(any())).thenReturn(true);
    when(() => storage.getThemeMode()).thenReturn('system');
    when(() => storage.getLastRead()).thenReturn(null);
    when(() => storage.getBookmarks()).thenReturn([]);
    when(() => storage.getProgressTrackingMode()).thenReturn('off');
    when(() => storage.checkAutoPlay()).thenReturn(false);

    // Readers stay on their loading state: these tests only cover navigation.
    quran = MockQuranRepository();
    when(() => quran.getSurah(any()))
        .thenAnswer((_) => Completer<Surah>().future);
    when(() => quran.getSurahs(any()))
        .thenAnswer((_) => Completer<List<Surah>>().future);

    audioPlayer = AudioPlayer();
    final audio = getIt<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(audioPlayer);
    when(() => audio.stop(trackEvent: any(named: 'trackEvent')))
        .thenAnswer((_) async {});
    when(() => audio.setLoopMode(LoopMode.off)).thenAnswer((_) async {});

    notifications = getIt<NotificationService>() as MockNotificationService;

    getIt.registerSingleton<RecitationVerificationService>(
      RecitationVerificationService(),
    );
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

  /// Phone-sized, with smaller text because the test font is extra wide.
  void usePhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 0.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> openHome(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router.config(
            navigatorObservers: () => [AutoRouteObserver()],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
  }

  /// Opens home, then a legacy `Navigator.push` page like the test screens.
  Future<BuildContext> openLegacyPage(WidgetTester tester) async {
    await openHome(tester);

    unawaited(
      Navigator.of(tester.element(find.byType(MainMenu))).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('legacy page')),
        ),
      ),
    );
    await settle(tester);
    return tester.element(find.text('legacy page'));
  }

  testWidgets('next surah gets a fresh reader and back returns to the opener',
      (tester) async {
    final legacy = await openLegacyPage(tester);

    unawaited(legacy.pushSurahReader(findSurahByNumber(2)));
    await settle(tester);
    final first = tester.state(find.byType(QuranView));

    tester.element(find.byType(QuranView)).replaceSurahReader(
          findSurahByNumber(3),
        );
    await settle(tester);

    expect(tester.state(find.byType(QuranView)), isNot(same(first)));
    expect(
      tester.widget<QuranView>(find.byType(QuranView)).surah.number,
      3,
    );
    verify(() => quran.getSurah(3)).called(1);

    await router.maybePop();
    await settle(tester);
    expect(find.byType(QuranView), findsNothing);
    expect(find.text('legacy page'), findsOneWidget);
  });

  testWidgets('replacing with the same surah also rebuilds the reader',
      (tester) async {
    final legacy = await openLegacyPage(tester);

    unawaited(legacy.pushSurahReader(findSurahByNumber(2)));
    await settle(tester);
    final first = tester.state(find.byType(QuranView));

    tester.element(find.byType(QuranView)).replaceSurahReader(
          findSurahByNumber(2),
        );
    await settle(tester);

    expect(tester.state(find.byType(QuranView)), isNot(same(first)));
  });

  testWidgets('next juz gets a fresh reader', (tester) async {
    final legacy = await openLegacyPage(tester);

    unawaited(legacy.pushJuzReader(findJuzByNumber(1)));
    await settle(tester);
    final first = tester.state(find.byType(JuzQuranView));

    tester.element(find.byType(JuzQuranView)).replaceJuzReader(2);
    await settle(tester);

    expect(tester.state(find.byType(JuzQuranView)), isNot(same(first)));
    expect(
      tester.widget<JuzQuranView>(find.byType(JuzQuranView)).juz.number,
      2,
    );
  });

  testWidgets('back from a bookmarked surah returns to bookmarks, then home',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getBookmarks()).thenReturn([
      Bookmark(
        surah: findSurahByNumber(2),
        ayah: Ayah(numberInSurah: 5),
        viewContext: BookmarkViewContext.surah,
        timestamp: DateTime(2026),
      ),
    ]);
    await openHome(tester);

    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await settle(tester);
    expect(router.current.name, BookmarksRoute.name);

    await tester.tap(find.byIcon(Icons.menu_book_rounded));
    await settle(tester);
    final reader = tester.widget<QuranView>(find.byType(QuranView));
    expect(reader.surah.number, 2);
    expect(reader.initialAyahNumber, 5);

    tester.element(find.byType(QuranView)).replaceSurahReader(
          findSurahByNumber(3),
        );
    await settle(tester);

    await router.maybePop();
    await settle(tester);
    expect(find.byType(QuranView), findsNothing);
    expect(find.byType(BookmarksPage), findsOneWidget);

    await router.maybePop();
    await settle(tester);
    expect(find.byType(BookmarksPage), findsNothing);
    expect(router.current.name, MainMenuRoute.name);
  });

  testWidgets('a juz bookmark opens the juz reader at its verse',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getBookmarks()).thenReturn([
      Bookmark(
        surah: findSurahByNumber(114),
        ayah: Ayah(numberInSurah: 2),
        juzNumber: 30,
        viewContext: BookmarkViewContext.juz,
        timestamp: DateTime(2026),
      ),
    ]);
    await openHome(tester);

    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.menu_book_rounded));
    await settle(tester);
    final reader = tester.widget<JuzQuranView>(find.byType(JuzQuranView));
    expect(reader.juz.number, 30);
    expect(reader.initialSurahNumber, 114);
    expect(reader.initialAyahNumber, 2);
  });

  testWidgets('the last verse read opens again', (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getString('reading_places'))
        .thenReturn('[{"surah":2,"ayah":142,"juz":null}]');
    await openHome(tester);

    await tester.tap(find.text('Al-Baqara, Verse 142'));
    await settle(tester);

    final reader = tester.widget<QuranView>(find.byType(QuranView));
    expect(reader.surah.number, 2);
    expect(reader.initialAyahNumber, 142);
  });

  testWidgets('the last verse read in a juz opens again in that juz',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getString('reading_places'))
        .thenReturn('[{"surah":114,"ayah":2,"juz":30}]');
    await openHome(tester);

    await tester.tap(find.text('Juz 30, An-Naas, Verse 2'));
    await settle(tester);

    final reader = tester.widget<JuzQuranView>(find.byType(JuzQuranView));
    expect(reader.juz.number, 30);
    expect(reader.initialSurahNumber, 114);
    expect(reader.initialAyahNumber, 2);
  });

  testWidgets('home shows a place saved in the reader', (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    await openHome(tester);
    expect(find.text('Continue reading'), findsNothing);

    unawaited(router.push(const BookmarksRoute()));
    await settle(tester);
    when(() => storage.getString('reading_places'))
        .thenReturn('[{"surah":2,"ayah":142,"juz":null}]');

    await router.maybePop();
    await settle(tester);
    expect(find.text('Al-Baqara, Verse 142'), findsOneWidget);
  });

  testWidgets('closing Continue reading shows the place before it',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    var places = '[{"surah":18,"ayah":1,"juz":null},'
        '{"surah":2,"ayah":142,"juz":null}]';
    when(() => storage.getString('reading_places')).thenAnswer((_) => places);
    when(() => storage.setString('reading_places', any()))
        .thenAnswer((call) async {
      places = call.positionalArguments[1] as String;
      return true;
    });
    await openHome(tester);
    expect(find.text('Al-Kahf, Verse 1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await settle(tester);
    expect(find.text('Al-Baqara, Verse 142'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await settle(tester);
    expect(find.text('Continue reading'), findsNothing);
  });

  group('player bar', () {
    AudioCenter openPlayer(WidgetTester tester) {
      final center =
          ProviderScope.containerOf(tester.element(find.byType(MainMenu)))
              .read(audioCenterProvider.notifier);
      center.state =
          center.state.withAudio(surahNumber: 2, surahName: 'Al-Baqara');
      return center;
    }

    testWidgets('stays on every tab and opens what is playing', (tester) async {
      await openHome(tester);
      expect(find.byType(NowPlayingBar), findsNothing);

      openPlayer(tester);
      await settle(tester);
      expect(find.byType(NowPlayingBar), findsOneWidget);

      await tester.tap(find.byType(PillNavItem).at(1));
      await settle(tester);
      await tester.tap(find.text('Now Playing'));
      await settle(tester);
      expect(
        tester.widget<QuranView>(find.byType(QuranView)).surah.number,
        2,
      );
    });

    testWidgets('closing it stops the audio', (tester) async {
      final audio = GetIt.instance<AudioServices>() as MockAudioServices;
      when(() => audio.stop(audioName: any(named: 'audioName')))
          .thenAnswer((_) async {});
      await openHome(tester);
      final center = openPlayer(tester);
      await settle(tester);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await settle(tester);
      expect(find.byType(NowPlayingBar), findsNothing);
      verify(() => audio.stop(audioName: 'Al-Baqara')).called(1);
      // Otherwise playing it again would resume it without the bar.
      expect(center.current.currentSurahNumber, isNull);
    });
  });

  for (final (link, surah, ayah) in [
    ('/surah/2', 2, null),
    ('/surah/2?ayah=5', 2, 5),
    ('/surah/1?ayah=300', 1, 7),
    ('/surah/1?ayah=0', 1, 1),
  ]) {
    testWidgets('link $link opens surah $surah at verse $ayah', (tester) async {
      await openHome(tester);
      unawaited(router.pushPath(link));
      await settle(tester);

      final reader = tester.widget<QuranView>(find.byType(QuranView));
      expect(reader.surah.number, surah);
      expect(reader.initialAyahNumber, ayah);
    });
  }

  testWidgets('a juz link opens at its verse', (tester) async {
    await openHome(tester);
    unawaited(router.pushPath('/juz/30?surah=114&ayah=2'));
    await settle(tester);

    final reader = tester.widget<JuzQuranView>(find.byType(JuzQuranView));
    expect(reader.juz.number, 30);
    expect(reader.initialSurahNumber, 114);
    expect(reader.initialAyahNumber, 2);
  });

  testWidgets('home does not show a bookmark as the place to continue',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getBookmarks()).thenReturn([
      Bookmark(
        surah: findSurahByNumber(2),
        ayah: Ayah(numberInSurah: 5),
        viewContext: BookmarkViewContext.surah,
        timestamp: DateTime(2026),
      ),
    ]);
    await openHome(tester);
    expect(find.text('Continue reading'), findsNothing);
  });

  testWidgets('dashboard shows reading progress made since it was left',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getProgressTrackingMode()).thenReturn('smart');
    when(() => storage.getCompletionPercentage()).thenReturn(0);
    when(() => storage.getTotalReadCount()).thenReturn(0);
    await openHome(tester);
    expect(find.textContaining('0 of'), findsOneWidget);

    unawaited(router.push(const BookmarksRoute()));
    await settle(tester);
    when(() => storage.getTotalReadCount()).thenReturn(7);

    await router.maybePop();
    await settle(tester);
    expect(find.textContaining('7 of'), findsOneWidget);
  });

  testWidgets('custom surah test gets the selected surahs, back keeps the list',
      (tester) async {
    await openHome(tester);
    unawaited(router.push(const SurahListRoute()));
    await settle(tester);

    await tester.tap(find.text('Al-Baqara'));
    await tester.tap(find.text('Al-Faatiha'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(
      tester.widget<TestBySurah>(find.byType(TestBySurah)).surahNumbers,
      [1, 2],
    );

    await router.maybePop();
    await settle(tester);
    expect(router.current.name, SurahListRoute.name);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('juz list opens the test for the tapped juz', (tester) async {
    await openHome(tester);
    unawaited(router.push(const JuzListRoute()));
    await settle(tester);

    await tester.tap(find.byType(JuzCard).at(1));
    await settle(tester);
    expect(tester.widget<TestByJuz>(find.byType(TestByJuz)).juzNumber, 2);

    await router.maybePop();
    await settle(tester);
    expect(router.current.name, JuzListRoute.name);
  });

  testWidgets('Test tab shows the latest test after coming back from one',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getLastRead())
        .thenReturn((findSurahByNumber(2), Ayah(numberInSurah: 5)));
    await openHome(tester);
    expect(find.text('Verse 5'), findsNothing);

    await tester.tap(find.byType(PillNavItem).at(1));
    await settle(tester);
    await tester.tap(find.text('Verse 5'));
    await settle(tester);
    final test = tester.widget<TestBySurah>(find.byType(TestBySurah));
    expect(test.surahNumber, 2);
    expect(test.ayahNumber, 5);
    when(() => storage.getLastRead())
        .thenReturn((findSurahByNumber(2), Ayah(numberInSurah: 9)));

    await router.maybePop();
    await settle(tester);
    expect(find.text('Verse 9'), findsOneWidget);
  });

  testWidgets('Test tab hides an empty test saved by an older version',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getLastRead()).thenReturn((Surah(), Ayah()));
    await openHome(tester);

    await tester.tap(find.byType(PillNavItem).at(1));
    await settle(tester);
    expect(find.text('By Juz'), findsOneWidget);
    expect(find.byType(ContinueLastTestCard), findsNothing);
  });

  group('adhkar', () {
    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('flutter_tts'),
        (_) async => 1,
      );
    });

    for (final (card, title) in [
      ('Morning', 'morning and evening'),
      ('Before sleeping', 'before sleeping'),
      ('Waking up', 'waking up'),
    ]) {
      testWidgets('$card opens its own list and verse, back returns home',
          (tester) async {
        usePhoneSize(tester);
        await openHome(tester);
        await tester.tap(find.byIcon(Icons.spa_outlined));
        await settle(tester);

        await tester.ensureVisible(find.text(card));
        await tester.tap(find.text(card));
        await settle(tester);
        final list = tester.widget<AdhkarListPage>(find.byType(AdhkarListPage));
        final adhkar = AdhkarService.getById(list.adhkarId);
        expect(adhkar.title.toLowerCase(), contains(title));
        expect(find.text(adhkar.title), findsOneWidget);

        await tester.tap(find.text('2'));
        await settle(tester);
        final detail =
            tester.widget<AdhkarDetailPage>(find.byType(AdhkarDetailPage));
        expect(detail.adhkarId, list.adhkarId);
        expect(detail.initialIndex, 1);

        await router.maybePop();
        await settle(tester);
        expect(router.current.name, AdhkarListRoute.name);

        await router.maybePop();
        await settle(tester);
        expect(router.current.name, MainMenuRoute.name);
        expect(find.text(card), findsOneWidget);
      });
    }
  });

  group('adhkar reminders', () {
    late Map<String, String> saved;

    setUp(() {
      saved = {};
      final storage = GetIt.instance<IStorageService>() as MockIStorageService;
      when(() => storage.getString(any(that: startsWith('adhkar_reminder'))))
          .thenAnswer((call) => saved[call.positionalArguments.first]);
      when(() => storage.setString(any(), any())).thenAnswer((call) async {
        saved[call.positionalArguments.first as String] =
            call.positionalArguments.last as String;
        return true;
      });

      registerFallbackValue(const TimeOfDay(hour: 0, minute: 0));
      when(
        () => notifications.scheduleAdhkarReminder(
          id: any(named: 'id'),
          time: any(named: 'time'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          channelName: any(named: 'channelName'),
          adhkarId: any(named: 'adhkarId'),
        ),
      ).thenAnswer((_) async {});
    });

    Future<void> openAdhkar(WidgetTester tester) async {
      usePhoneSize(tester);
      await openHome(tester);
      await tester.tap(find.byIcon(Icons.spa_outlined));
      await settle(tester);
    }

    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byIcon(Icons.settings).last);
      await settle(tester);
    }

    Finder switchAt(int index) => find.byType(Switch).at(index);
    bool isOn(WidgetTester tester, int index) =>
        tester.widget<Switch>(switchAt(index)).value;

    testWidgets('the switch is still on after closing the sheet',
        (tester) async {
      when(() => notifications.requestPermissions())
          .thenAnswer((_) async => true);
      await openAdhkar(tester);
      await openSettings(tester);
      expect(isOn(tester, 0), isFalse);

      await tester.tap(switchAt(1));
      await settle(tester);
      await router.maybePop();
      await settle(tester);
      expect(find.byType(Switch), findsNothing);

      // Turning one on also answers the card.
      expect(find.text('Turn on'), findsNothing);

      await openSettings(tester);
      expect(isOn(tester, 0), isFalse);
      expect(isOn(tester, 1), isTrue);
    });

    testWidgets('the card turns both on and goes away', (tester) async {
      when(() => notifications.requestPermissions())
          .thenAnswer((_) async => true);
      await openAdhkar(tester);
      expect(find.textContaining('6:00 AM'), findsOneWidget);

      await tester.tap(find.text('Turn on'));
      await settle(tester);
      expect(find.text('Turn on'), findsNothing);
      verify(() => notifications.requestPermissions()).called(1);

      await openSettings(tester);
      expect(isOn(tester, 0), isTrue);
      expect(isOn(tester, 1), isTrue);
    });

    testWidgets('the card stays away after Not now', (tester) async {
      await openAdhkar(tester);
      await tester.tap(find.text('Not now'));
      await settle(tester);
      expect(find.text('Turn on'), findsNothing);

      // As after a restart: a new page, the same storage.
      await tester.pumpWidget(const SizedBox());
      router = AppRouter(navigatorKey: appNavigatorKey);
      await openAdhkar(tester);
      expect(find.text('Turn on'), findsNothing);
      verifyNever(() => notifications.requestPermissions());

      await openSettings(tester);
      expect(isOn(tester, 0), isFalse);
      expect(isOn(tester, 1), isFalse);
    });

    testWidgets('the card says why when notifications are not allowed',
        (tester) async {
      when(() => notifications.requestPermissions())
          .thenAnswer((_) async => false);
      await openAdhkar(tester);
      await tester.tap(find.text('Turn on'));
      await settle(tester);

      expect(find.textContaining('Notifications are off'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(saved, isEmpty);
    });

    testWidgets('says why when notifications are not allowed', (tester) async {
      when(() => notifications.requestPermissions())
          .thenAnswer((_) async => false);
      await openAdhkar(tester);
      await openSettings(tester);

      await tester.tap(switchAt(0));
      await settle(tester);

      expect(isOn(tester, 0), isFalse);
      expect(find.textContaining('Notifications are off'), findsOneWidget);
      expect(saved, isEmpty);
    });
  });

  testWidgets('coming back home asks for a review once it is due',
      (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.britannio.in_app_review'),
      (call) async {
        calls.add(call.method);
        return call.method == 'isAvailable' ? true : null;
      },
    );
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getBool('has_rated_app')).thenReturn(false);
    when(() => storage.getInt(any())).thenReturn(null);
    when(() => storage.getString('app_first_launch')).thenReturn('2026-01-01');
    when(() => storage.getInt('surahs_listened')).thenReturn(1);
    when(() => storage.setInt(any(), any())).thenAnswer((_) async => true);
    await openHome(tester);
    expect(calls, isEmpty);

    unawaited(router.push(const BookmarksRoute()));
    await settle(tester);
    expect(calls, isEmpty);

    await router.maybePop();
    await settle(tester);
    expect(calls, ['isAvailable', 'requestReview']);
  });

  testWidgets('dashboard shows cleared progress after leaving insights',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    var read = 7;
    when(() => storage.getProgressTrackingMode()).thenReturn('smart');
    when(() => storage.getCompletionPercentage()).thenReturn(0);
    when(() => storage.getCompletedSurahsCount()).thenReturn(0);
    when(() => storage.getSurahReadCount(any())).thenReturn(0);
    when(() => storage.getTotalReadCount()).thenAnswer((_) => read);
    when(() => storage.clearAllProgress()).thenAnswer((_) async => read = 0);
    await openHome(tester);

    await tester.tap(find.textContaining('7 of'));
    await settle(tester);
    expect(router.current.name, ReadingInsightsRoute.name);
    await tester.tap(find.byIcon(Icons.delete_sweep_rounded));
    await settle(tester);
    await tester.tap(find.text('Reset All'));
    await settle(tester);

    await router.maybePop();
    await settle(tester);
    expect(router.current.name, MainMenuRoute.name);
    expect(find.textContaining('0 of'), findsOneWidget);
  });

  group('settings and downloads', () {
    setUp(() {
      final getIt = GetIt.instance;
      final storage = getIt<IStorageService>() as MockIStorageService;
      when(() => storage.getReciterId()).thenReturn('ar.alafasy');
      when(() => storage.getBool('keep_screen_awake')).thenReturn(false);
      when(() => storage.setString(any(), any())).thenAnswer((_) async => true);
      PackageInfo.setMockInitialValues(
        appName: 'Hafiz Pro',
        packageName: 'test',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );

      getIt.registerSingleton<SurahSource>(MockSurahSource());
    });

    testWidgets('back from downloads returns to settings, then home',
        (tester) async {
      await openHome(tester);

      await tester.tap(find.byIcon(Icons.settings).first);
      await settle(tester);
      expect(router.current.name, SettingsRoute.name);

      await tester.ensureVisible(find.text('Audio Downloads'));
      await tester.tap(find.text('Audio Downloads'));
      await settle(tester);
      expect(router.current.name, DownloadManagerRoute.name);

      await router.maybePop();
      await settle(tester);
      expect(router.current.name, SettingsRoute.name);

      await router.maybePop();
      await settle(tester);
      expect(router.current.name, MainMenuRoute.name);
    });

    testWidgets('the reader layout can be changed from settings',
        (tester) async {
      final storage = GetIt.instance<IStorageService>() as MockIStorageService;
      await openHome(tester);
      await tester.tap(find.byIcon(Icons.settings).first);
      await settle(tester);

      await tester.tap(find.text('Reading Preferences'));
      await settle(tester);
      await tester.dragUntilVisible(
        find.text('Mushaf'),
        find.byType(ReadingPreferencesSheet),
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('Mushaf'));
      await settle(tester);
      await tester.tap(find.text('Mushaf'));
      await settle(tester);

      verify(() => storage.setString(quranReaderViewModeKey, 'mushaf'))
          .called(1);
      expect(find.byType(ReadingPreferencesSheet), findsNothing);
      expect(router.current.name, SettingsRoute.name);
    });

    testWidgets('the theme is chosen in settings', (tester) async {
      final storage = GetIt.instance<IStorageService>() as MockIStorageService;
      when(() => storage.setThemeMode(any())).thenAnswer((_) async => true);
      await openHome(tester);
      await tester.tap(find.byIcon(Icons.settings).first);
      await settle(tester);

      await tester.ensureVisible(find.text('Theme'));
      await tester.tap(find.text('Theme'));
      await settle(tester);
      await tester.tap(find.text('Dark'));
      await settle(tester);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsScreen)),
      );
      expect(container.read(themeProvider), ThemeMode.dark);
      expect(find.text('Dark'), findsOneWidget);
      verify(() => storage.setThemeMode('dark')).called(1);
    });

    testWidgets('messages on home stay above the menu', (tester) async {
      usePhoneSize(tester);
      await openHome(tester);

      await tester.binding.handlePopRoute();
      await settle(tester);

      final message = tester.getRect(find.text('Press back again to exit'));
      final menu = tester.getRect(find.byType(BottomPillNav));
      expect(message.bottom, lessThan(menu.top));
      expect(menu.bottom, lessThan(932));
    });

    testWidgets('Rate Us opens the store page without asking for stars',
        (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('dev.britannio.in_app_review'),
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      final storage = GetIt.instance<IStorageService>() as MockIStorageService;
      when(() => storage.setBool(any(), any())).thenAnswer((_) async => true);
      await openHome(tester);
      await tester.tap(find.byIcon(Icons.settings).first);
      await settle(tester);

      await tester.ensureVisible(find.text('Rate Us'));
      await tester.tap(find.text('Rate Us'));
      await settle(tester);

      expect(calls, ['openStoreListing']);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final (name, show, button) in [
      ('offline sheet', AppMessenger.showOfflineAudioDialog, 'Go to Downloads'),
      (
        'downloads prompt',
        AppMessenger.showOfflineOnboardingPrompt,
        'Manage Downloads',
      ),
    ]) {
      testWidgets('$name closes and opens downloads, back returns home',
          (tester) async {
        await openHome(tester);
        show();
        await settle(tester);

        await tester.ensureVisible(find.text(button));
        await tester.tap(find.text(button));
        await settle(tester);
        expect(find.text(button), findsNothing);
        expect(router.current.name, DownloadManagerRoute.name);

        await router.maybePop();
        await settle(tester);
        expect(router.current.name, MainMenuRoute.name);
        expect(find.text(button), findsNothing);
      });
    }
  });
}
