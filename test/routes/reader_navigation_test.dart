import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/main_menu.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/onboarding_screen.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/util/theme_controller.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../test_helper.dart';

class MockSurahServices extends Mock implements SurahServices {}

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

    // Readers stay on their loading state: these tests only cover navigation.
    surahServices = MockSurahServices();
    when(() => surahServices.getSurah(any()))
        .thenAnswer((_) => Completer<Surah>().future);

    audioPlayer = AudioPlayer();
    final audio = getIt<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(audioPlayer);

    getIt.registerSingleton<SurahServices>(surahServices);
    getIt.registerSingleton<ThemeController>(ThemeController());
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

  /// Opens home, then a legacy `Navigator.push` page like bookmarks/tests.
  Future<BuildContext> openLegacyPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router.config(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);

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
}
