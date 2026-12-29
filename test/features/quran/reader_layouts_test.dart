import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_top_bar.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

class MockAudioServices extends Mock implements AudioServices {}

void main() {
  final getIt = GetIt.instance;
  late IStorageService storage;
  late MockQuranRepository quran;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  Surah surahWithVerses(int number) {
    final surah = findSurahByNumber(number);
    return surah.copyWith(
      ayahs: [
        for (var i = 1; i <= surah.numberOfAyahs; i++)
          Ayah(numberInSurah: i, text: 'verse $number:$i', page: 582),
      ],
    );
  }

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    storage = SharedPrefsStorageService(await SharedPreferences.getInstance());

    quran = MockQuranRepository();
    when(() => quran.getSurah(any())).thenAnswer(
        (call) async => surahWithVerses(call.positionalArguments.first as int));
    when(() => quran.getSurahs(any())).thenAnswer((call) async => [
          for (final number in call.positionalArguments.first as List<int>)
            surahWithVerses(number),
        ]);

    final audioPlayer = AudioPlayer();
    addTearDown(audioPlayer.dispose);
    final audio = MockAudioServices();
    when(() => audio.audioPlayer).thenReturn(audioPlayer);

    getIt
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioServices>(audio);
  });

  tearDown(getIt.reset);

  Future<void> openReader(
    WidgetTester tester,
    Widget reader,
    QuranReaderViewMode mode,
  ) async {
    await setQuranReaderViewModePreference(storage, mode);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: reader,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }

  Finder verse(String text) => find.textContaining(text, findRichText: true);

  for (final mode in QuranReaderViewMode.values) {
    testWidgets('surah reader shows its verses in ${mode.name} layout',
        (tester) async {
      await openReader(tester, QuranView(surah: findSurahByNumber(78)), mode);

      expect(verse('verse 78:1'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('juz reader shows its verses in ${mode.name} layout',
        (tester) async {
      await openReader(tester, JuzQuranView(juz: findJuzByNumber(30)), mode);

      expect(verse('verse 78:1'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('juz list opens at a verse, under the right surah title',
      (tester) async {
    await openReader(
      tester,
      JuzQuranView(
        juz: findJuzByNumber(30),
        initialSurahNumber: 112,
        initialAyahNumber: 1,
      ),
      QuranReaderViewMode.normal,
    );

    expect(verse('verse 112:1'), findsOneWidget);
    expect(find.text(findSurahByNumber(112).englishName), findsWidgets);
    expect(find.text(Bismillah.glyph), findsWidgets);
    expect(verse('verse 78:1'), findsNothing);
  });

  testWidgets('changing the reader settings keeps the current verse',
      (tester) async {
    await openReader(
      tester,
      QuranView(surah: findSurahByNumber(78), initialAyahNumber: 30),
      QuranReaderViewMode.verseFocus,
    );
    expect(verse('verse 78:30'), findsOneWidget);

    await setQuranReaderViewModePreference(storage, QuranReaderViewMode.mushaf);
    tester.widget<ReaderTopBar>(find.byType(ReaderTopBar)).onSettingsChanged();
    await tester.pumpAndSettle();

    final panel =
        tester.widget<QuranMushafPanel>(find.byType(QuranMushafPanel));
    expect(panel.playingIndexNotifier.value, 29);
  });
}
