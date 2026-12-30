import 'dart:io';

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
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

void main() {
  final getIt = GetIt.instance;
  late IStorageService storage;
  late MockQuranRepository quran;

  /// Taller than the screen in every layout.
  const longVerse = 10;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  Surah surahWithVerses(int number) {
    final surah = findSurahByNumber(number);
    return surah.copyWith(
      ayahs: [
        for (var i = 1; i <= surah.numberOfAyahs; i++)
          Ayah(
            numberInSurah: i,
            text: 'verse $number:$i ${'word ' * (i == longVerse ? 400 : 12)}',
          ),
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

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Reading time is measured with the real clock. This blocks, because waiting
  /// with a future would let the fonts try to load.
  void read({int milliseconds = 1600}) =>
      sleep(Duration(milliseconds: milliseconds));

  Future<void> open(WidgetTester tester, Widget reader) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      ),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => reader));
    await settle(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    await settle(tester);
    expect(tester.takeException(), isNull);
  }

  /// Each reader at a verse of surah 79, which is the second one in juz 30.
  final readers = <String, Widget Function(int ayah)>{
    'surah': (ayah) =>
        QuranView(surah: findSurahByNumber(79), initialAyahNumber: ayah),
    'juz': (ayah) => JuzQuranView(
          juz: findJuzByNumber(30),
          initialSurahNumber: 79,
          initialAyahNumber: ayah,
        ),
  };

  for (final MapEntry(key: name, value: reader) in readers.entries) {
    for (final mode in QuranReaderViewMode.values) {
      group('$name reader, ${mode.name} layout', () {
        setUp(() => setQuranReaderViewModePreference(storage, mode));

        testWidgets('saves the verses that were on screen, and only those',
            (tester) async {
          await open(tester, reader(20));
          read();
          // The list shows two verses at once. The others move on to the next.
          if (mode != QuranReaderViewMode.normal) {
            mode == QuranReaderViewMode.verseFocus
                ? await tester.flingFrom(
                    const Offset(200, 130), const Offset(400, 0), 1500)
                : await tester.dragFrom(
                    const Offset(400, 400), const Offset(0, -200));
            await settle(tester);
            read();
          }
          await leave(tester);

          final verses = storage.getReadAyahs(79);
          expect(verses, containsAll([20, 21]));
          expect(verses.length, lessThan(8));
          expect(storage.getTotalReadCount(), verses.length);
        });

        testWidgets('saves a verse taller than the screen', (tester) async {
          await open(tester, reader(longVerse));
          read(milliseconds: 5100);
          await leave(tester);

          expect(storage.getReadAyahs(79), contains(longVerse));
        });
      });
    }

    testWidgets('$name reader saves when the app goes to the background',
        (tester) async {
      await setQuranReaderViewModePreference(
          storage, QuranReaderViewMode.normal);
      await open(tester, reader(20));
      read();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(storage.getReadAyahs(79), containsAll([20, 21]));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  testWidgets('mark as read in a juz names the surah, and can be undone',
      (tester) async {
    await storage.setProgressTrackingMode('manual');
    await open(tester, readers['juz']!(2));

    await tester.tap(find.byIcon(Icons.done_all).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final lastRead = storage.getReadAyahs(79).length;
    expect(lastRead, greaterThan(0));
    expect(storage.getSurahReadCount(78), 40);
    expect(
      find.text('An-Naazi`aat: Progress updated to Ayah $lastRead'),
      findsOneWidget,
    );

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(storage.getTotalReadCount(), 0);
    await tester.pump(const Duration(seconds: 5));
  });
}
