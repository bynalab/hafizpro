import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/bookmark/bookmarks_page.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/juz/test_by_juz.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/main_menu.dart';
import 'package:hafiz_test/main_menu/widgets.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/onboarding_screen.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/ayah.services.dart';
import 'package:hafiz_test/services/recitation_verification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/surah/test_by_surah.dart';
import 'package:hafiz_test/util/theme_controller.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../test_helper.dart';

class MockSurahServices extends Mock implements SurahServices {}

class MockAyahServices extends Mock implements AyahServices {}

void main() {
  late AudioPlayer audioPlayer;
  late MockSurahServices surahServices;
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
    surahServices = MockSurahServices();
    when(() => surahServices.getSurah(any()))
        .thenAnswer((_) => Completer<Surah>().future);

    audioPlayer = AudioPlayer();
    final audio = getIt<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(audioPlayer);
    when(() => audio.stop(trackEvent: any(named: 'trackEvent')))
        .thenAnswer((_) async {});
    when(() => audio.setLoopMode(LoopMode.off)).thenAnswer((_) async {});

    getIt.registerSingleton<SurahServices>(surahServices);
    getIt.registerSingleton<ThemeController>(ThemeController());

    final ayahServices = MockAyahServices();
    when(() => ayahServices.getRandomAyahFromJuz(any()))
        .thenAnswer((_) => Completer<Ayah>().future);
    getIt.registerSingleton<AyahServices>(ayahServices);
    getIt.registerSingleton<RecitationVerificationService>(
      RecitationVerificationService(),
    );
    router = AppRouter();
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

  Future<void> openHome(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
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
    verify(() => surahServices.getSurah(3)).called(1);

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

    await tester.ensureVisible(find.text('See All'));
    await tester.tap(find.text('See All'));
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

  testWidgets('dashboard drops a bookmark deleted on the bookmarks page',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    var bookmarks = [
      Bookmark(
        surah: findSurahByNumber(2),
        ayah: Ayah(numberInSurah: 5),
        viewContext: BookmarkViewContext.surah,
        timestamp: DateTime(2026),
      ),
    ];
    when(() => storage.getBookmarks()).thenAnswer((_) => bookmarks);
    when(() => storage.removeBookmark(2, 5)).thenAnswer((_) async {
      bookmarks = [];
    });
    await openHome(tester);

    await tester.ensureVisible(find.text('See All'));
    await tester.tap(find.text('See All'));
    await settle(tester);
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await settle(tester);
    await tester.tap(find.text('Yes'));
    await settle(tester);

    await router.maybePop();
    await settle(tester);
    expect(router.current.name, MainMenuRoute.name);
    expect(find.text('See All'), findsNothing);
  });

  testWidgets('dashboard shows a bookmark added in the reader', (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    await openHome(tester);
    expect(find.text('See All'), findsNothing);

    unawaited(
      tester.element(find.byType(MainMenu)).pushSurahReader(
            findSurahByNumber(2),
          ),
    );
    await settle(tester);
    when(() => storage.getBookmarks()).thenReturn([
      Bookmark(
        surah: findSurahByNumber(2),
        ayah: Ayah(numberInSurah: 5),
        viewContext: BookmarkViewContext.surah,
        timestamp: DateTime(2026),
      ),
    ]);

    await router.maybePop();
    await settle(tester);
    expect(find.text('See All'), findsOneWidget);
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
    unawaited(router.push(SurahListRoute()));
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

  testWidgets('dashboard shows the latest test after coming back from one',
      (tester) async {
    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getLastRead())
        .thenReturn((findSurahByNumber(2), Ayah(numberInSurah: 5)));
    await openHome(tester);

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
}
