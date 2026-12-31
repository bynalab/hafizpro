import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_place_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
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
          Ayah(numberInSurah: i, text: 'verse $number:$i ${'word ' * 12}'),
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

  /// Opens [reader] and stays long enough for it to count as reading.
  Future<void> open(
    WidgetTester tester,
    Widget reader, {
    Duration stay = const Duration(seconds: 10),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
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
    await tester.pump(stay);
  }

  /// Goes back, and returns the place as soon as home would read it.
  Future<(int, int, int?)?> leave(WidgetTester tester) async {
    await tester.state<NavigatorState>(find.byType(Navigator)).maybePop();
    final place = ReadingPlaceRepository(storage).get();
    await settle(tester);
    expect(tester.takeException(), isNull);
    return place == null
        ? null
        : (place.surahNumber, place.ayahNumber, place.juzNumber);
  }

  Widget surah(int? ayah) =>
      QuranView(surah: findSurahByNumber(78), initialAyahNumber: ayah);

  /// Juz 30, at a verse of its second surah.
  Widget juz(int ayah) => JuzQuranView(
        juz: findJuzByNumber(30),
        initialSurahNumber: 79,
        initialAyahNumber: ayah,
      );

  for (final mode in QuranReaderViewMode.values) {
    group('${mode.name} layout', () {
      setUp(() => setQuranReaderViewModePreference(storage, mode));

      testWidgets('leaving where a reader opened keeps the same verse',
          (tester) async {
        for (final ayah in [1, 2, 17, 25]) {
          await open(tester, surah(ayah));
          expect(await leave(tester), (78, ayah, null));

          await open(tester, juz(ayah));
          expect(await leave(tester), (79, ayah, 30));
        }
      });

      testWidgets('a surah opened from the start is at verse 1',
          (tester) async {
        await open(tester, surah(null));
        expect(await leave(tester), (78, 1, null));
      });

      testWidgets('moving on by hand saves the new verse', (tester) async {
        for (final (reader, surahNumber) in [(surah(15), 78), (juz(15), 79)]) {
          await open(tester, reader);
          if (mode == QuranReaderViewMode.verseFocus) {
            // Verses turn to the right, like the pages of an Arabic book.
            await tester.flingFrom(
                const Offset(200, 130), const Offset(400, 0), 1500);
          } else {
            await tester.dragFrom(
                const Offset(400, 500), const Offset(0, -400));
          }
          await settle(tester);
          final (savedSurah, ayah, _) = (await leave(tester))!;
          expect(savedSurah, surahNumber);
          expect(
            ayah,
            mode == QuranReaderViewMode.verseFocus
                ? 16
                : inInclusiveRange(16, 20),
          );

          // It opens there again, and stays there.
          await open(tester, surahNumber == 78 ? surah(ayah) : juz(ayah));
          expect((await leave(tester))!.$2, ayah);
        }
      });
    });
  }

  testWidgets('the place is saved when the app goes to the background',
      (tester) async {
    await setQuranReaderViewModePreference(storage, QuranReaderViewMode.normal);
    await open(tester, surah(17));
    expect(ReadingPlaceRepository(storage).get(), isNull);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(ReadingPlaceRepository(storage).get()?.ayahNumber, 17);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('a quick look at another surah or juz keeps the old place',
      (tester) async {
    const place = ReadingPlace(surahNumber: 2, ayahNumber: 142);
    await ReadingPlaceRepository(storage).save(place);

    for (final reader in [surah(17), juz(17)]) {
      await open(tester, reader, stay: const Duration(seconds: 3));
      expect(await leave(tester), (2, 142, null));
    }
  });

  testWidgets('a very short surah needs less time', (tester) async {
    const stay = Duration(seconds: 3);
    await open(tester, surah(17), stay: stay);
    expect(await leave(tester), isNull);

    await open(tester, QuranView(surah: findSurahByNumber(108)), stay: stay);
    expect(await leave(tester), (108, 1, null));
  });

  testWidgets('leaving before the verses load keeps the old place',
      (tester) async {
    const place = ReadingPlace(surahNumber: 2, ayahNumber: 142);
    await ReadingPlaceRepository(storage).save(place);
    when(() => quran.getSurah(any()))
        .thenAnswer((_) => Completer<Surah>().future);
    when(() => quran.getSurahs(any()))
        .thenAnswer((_) => Completer<List<Surah>>().future);

    for (final reader in [surah(17), juz(17)]) {
      await open(tester, reader);
      expect(await leave(tester), (2, 142, null));
    }
  });

  group('removing a place', () {
    late ReadingPlaceRepository places;
    setUp(() => places = ReadingPlaceRepository(storage));

    Future<void> read(int surah, int ayah, {int? juz}) => places.save(
          ReadingPlace(surahNumber: surah, ayahNumber: ayah, juzNumber: juz),
        );
    (int, int, int?)? newest() {
      final place = places.get();
      return place == null
          ? null
          : (place.surahNumber, place.ayahNumber, place.juzNumber);
    }

    test('brings back the one before, then hides the card', () async {
      await read(2, 142);
      await read(18, 1);
      await places.removeNewest();
      expect(newest(), (2, 142, null));
      await places.removeNewest();
      expect(newest(), isNull);
      await places.removeNewest();
      expect(newest(), isNull);
    });

    test('does not go back through verses already read past', () async {
      await read(18, 10);
      await read(2, 142);
      await read(2, 150);
      await places.removeNewest();
      expect(newest(), (18, 10, null));
    });

    test('opening the same surah from the start keeps the later place',
        () async {
      await read(2, 142);
      await read(2, 1);
      expect(newest(), (2, 1, null));
      await places.removeNewest();
      expect(newest(), (2, 142, null));
    });

    test('a juz continues from one surah to the next', () async {
      await read(78, 30, juz: 30);
      await read(79, 2, juz: 30);
      await places.removeNewest();
      expect(newest(), isNull);
    });

    test('a surah and the juz it is in are separate places', () async {
      await read(78, 5);
      await read(78, 9, juz: 30);
      await places.removeNewest();
      expect(newest(), (78, 5, null));
    });
  });

  test('a bookmark becomes a place in the reader it was saved in', () {
    Bookmark bookmark(BookmarkViewContext viewContext) => Bookmark(
          surah: findSurahByNumber(79),
          ayah: Ayah(numberInSurah: 6),
          juzNumber: 30,
          viewContext: viewContext,
          timestamp: DateTime(2026),
        );

    expect(
      ReadingPlace.fromBookmark(bookmark(BookmarkViewContext.juz)).toJson(),
      {'surah': 79, 'ayah': 6, 'juz': 30},
    );
    expect(
      ReadingPlace.fromBookmark(bookmark(BookmarkViewContext.surah)).toJson(),
      {'surah': 79, 'ayah': 6, 'juz': null},
    );
  });
}
