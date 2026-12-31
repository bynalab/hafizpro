import 'dart:async';

import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_play_pause_button.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_expanded.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_collapsed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bismillah_line.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
import 'package:hafiz_test/util/internet_checker.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  late IStorageService storage;
  late StreamController<int?> tracks;
  late MockQuranRepository quran;
  late ProviderContainer container;
  late AudioCenter audio;

  /// The playlist and track the fake player has loaded.
  late List<AudioSource> playlist;
  int? track;
  late bool isPlaying;

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  setUp(() async {
    await GetIt.instance.reset();
    SharedPreferences.setMockInitialValues({});
    storage = SharedPrefsStorageService(await SharedPreferences.getInstance());
    tracks = StreamController<int?>.broadcast(sync: true);
    addTearDown(tracks.close);
    playlist = [];
    track = null;
    isPlaying = true;

    final player = MockAudioPlayer();
    when(() => player.playerStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.currentIndexStream).thenAnswer((_) => tracks.stream);
    when(() => player.errorStream).thenAnswer((_) => const Stream.empty());
    when(() => player.positionStream).thenAnswer((_) => const Stream.empty());
    when(() => player.durationStream).thenAnswer((_) => const Stream.empty());
    when(() => player.loopModeStream).thenAnswer((_) => const Stream.empty());
    when(() => player.speedStream).thenAnswer((_) => const Stream.empty());
    when(() => player.sequenceStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.hasNext).thenReturn(true);
    when(() => player.hasPrevious).thenReturn(true);
    when(() => player.loopMode).thenReturn(LoopMode.off);
    when(() => player.speed).thenReturn(1);
    when(() => player.duration).thenReturn(null);
    when(() => player.playing).thenAnswer((_) => isPlaying);
    when(() => player.currentIndex).thenAnswer((_) => track);
    when(() => player.sequence)
        .thenAnswer((_) => playlist.whereType<IndexedAudioSource>().toList());
    when(() => player.seek(any(), index: any(named: 'index')))
        .thenAnswer((call) async {
      track = call.namedArguments[#index] as int?;
      tracks.add(track);
    });

    final services = MockAudioServices();
    when(() => services.audioPlayer).thenReturn(player);
    when(() => services.setPlaylistAudio(any())).thenAnswer((call) async {
      playlist = call.positionalArguments.first as List<AudioSource>;
    });
    when(() => services.pause(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});
    when(() => services.stop(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});
    when(() => services.play(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});

    quran = MockQuranRepository();
    when(() => quran.getSurah(any(), forPlayback: any(named: 'forPlayback')))
        .thenAnswer((call) async {
      final surah = findSurahByNumber(call.positionalArguments.first as int);
      return surah.copyWith(
        ayahs: [
          for (var i = 1; i <= surah.numberOfAyahs; i++)
            Ayah(
              numberInSurah: i,
              text: 'verse $i ${'word ' * 12}',
              page: 582,
              audio: 'https://example.com/${surah.number}/$i.mp3',
            ),
        ],
      );
    });

    GetIt.instance
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioServices>(services);
    container = ProviderContainer(
      overrides: [quranRepositoryProvider.overrideWithValue(quran)],
    );
    addTearDown(container.dispose);
    audio = container.read(audioCenterProvider.notifier);
  });

  tearDown(GetIt.instance.reset);

  void goToTrack(int index) {
    track = index;
    tracks.add(index);
  }

  group('what is current', () {
    Future<QuranViewModel> openSurah(int number) async {
      final reader = container
          .listen(quranReaderViewModelProvider(number), (_, __) {})
          .read();
      reader.initiateListeners();
      await reader.initialize(number);
      return reader;
    }

    void expectBismillah(QuranViewModel reader) {
      expect(reader.currentBismillahNotifier.value, 0);
      expect(reader.playingIndexNotifier.value, isNull);
    }

    void expectVerse(QuranViewModel reader, int index) {
      expect(reader.currentBismillahNotifier.value, isNull);
      expect(reader.playingIndexNotifier.value, index);
    }

    test('the bismillah first, then the verses, and again on repeat', () async {
      final reader = await openSurah(78);
      expect(reader.currentBismillahNotifier.value, isNull);

      await reader.togglePlayPause();
      expectBismillah(reader);

      goToTrack(1);
      expectVerse(reader, 0);
      goToTrack(40);
      expectVerse(reader, 39);

      goToTrack(0);
      expectBismillah(reader);
    });

    test('play starts from the verse that was opened', () async {
      final reader = await openSurah(78);
      reader.playingIndexNotifier.goTo(19);
      await reader.togglePlayPause();

      expect(track, 19);
      expectVerse(reader, 19);
    });

    test('play starts from the verse opened while other audio plays', () async {
      await audio.toggleSurah(findSurahByNumber(79));
      final reader = await openSurah(78);
      reader.playingIndexNotifier.goTo(19);
      goToTrack(5);
      await reader.togglePlayPause();

      expect(track, 19);
      expectVerse(reader, 19);
    });

    test('play starts from a verse opened while paused at another', () async {
      final reader = await openSurah(78);
      await reader.togglePlayPause();
      goToTrack(4);
      isPlaying = false;
      reader.playingIndexNotifier.goTo(19);
      await reader.togglePlayPause();

      // The bismillah is the first track.
      expect(track, 20);
      expectVerse(reader, 19);
    });

    test('play carries on when paused at the same verse', () async {
      final reader = await openSurah(78);
      await reader.togglePlayPause();
      goToTrack(4);
      isPlaying = false;
      final player = audio.audioPlayer;
      clearInteractions(player);
      await reader.togglePlayPause();

      verifyNever(() => player.seek(any(), index: any(named: 'index')));
    });

    test('play starts from the beginning after the audio was closed', () async {
      final reader = await openSurah(78);
      await reader.togglePlayPause();
      goToTrack(4);
      await audio.stop();
      expect(reader.playingIndexNotifier.value, isNull);

      await reader.togglePlayPause();
      expect(track, 0);
      expectBismillah(reader);
    });

    test('keeps the opened verse when its audio fails to load', () async {
      final reader = await openSurah(78);
      reader.playingIndexNotifier.goTo(19);
      when(() => quran.getSurah(78, forPlayback: true))
          .thenThrow(NoInternetException());
      await reader.togglePlayPause();

      expect(reader.playingIndexNotifier.value, 19);
      expect(reader.isPlaylist, isFalse);
    });

    test('opening a surah while its bismillah plays', () async {
      await audio.toggleSurah(findSurahByNumber(78));

      expectBismillah(await openSurah(78));
    });

    test('opening a surah that is still loading', () async {
      final playing = audio.toggleSurah(findSurahByNumber(78));
      final reader = await openSurah(78);
      await playing;

      expectBismillah(reader);
    });

    test('tapping verse 1 plays the bismillah first', () async {
      final reader = await openSurah(78);

      reader.onAyahControlPressed(0);
      await pumpEventQueue();

      expectBismillah(reader);
    });

    test('playing from a later verse skips it', () async {
      final reader = await openSurah(78);

      reader.onAyahControlPressed(20);
      await pumpEventQueue();

      expectVerse(reader, 20);
    });

    test('Al-Fatihah and At-Tawbah start at verse 1', () async {
      for (final number in [1, 9]) {
        final reader = await openSurah(number);
        await reader.togglePlayPause();

        expectVerse(reader, 0);
      }
    });

    test('choosing a verse, or playing another surah, clears it', () async {
      final reader = await openSurah(78);
      await reader.togglePlayPause();
      reader.playingIndexNotifier.value = 10;
      expectVerse(reader, 10);

      goToTrack(0);
      expectBismillah(reader);
      await audio.toggleSurah(findSurahByNumber(112));
      expect(reader.currentBismillahNotifier.value, isNull);
    });

    test('verse 1 is current when the bismillah audio is missing', () async {
      when(() => quran.getSurah(1, forPlayback: true))
          .thenThrow(Exception('offline'));
      final reader = await openSurah(78);

      await reader.togglePlayPause();

      expectVerse(reader, 0);
    });
  });

  group('in a juz', () {
    // An-Naba has 40 verses, so An-Nazi'at starts at index 40.
    const nazi = 40;
    final juz30 = findJuzByNumber(30);

    void expectPosition(int verseIndex, {required bool isBismillah}) {
      expect(
        audio.current.juzPosition,
        (verseIndex: verseIndex, isBismillah: isBismillah),
      );
    }

    test('it plays before each surah, from its own source', () async {
      await audio.toggleJuz(juz30);

      expect(playlist, hasLength(564 + 37));
      expect(playlist.toSet(), hasLength(playlist.length));
      final bismillahs = playlist
          .cast<UriAudioSource>()
          .where((source) => source.uri.path == '/1/1.mp3');
      expect(bismillahs, hasLength(37));
    });

    test('verse numbers stay right after each one', () async {
      await audio.toggleJuz(juz30);
      goToTrack(0);
      expectPosition(0, isBismillah: true);
      goToTrack(1);
      expectPosition(0, isBismillah: false);
      goToTrack(40);
      expectPosition(39, isBismillah: false);
      goToTrack(41);
      expectPosition(nazi, isBismillah: true);
      goToTrack(42);
      expectPosition(nazi, isBismillah: false);
      goToTrack(600);
      expectPosition(563, isBismillah: false);
    });

    test('not in the middle of a surah, or before 1 and 9', () async {
      await audio.toggleJuz(findJuzByNumber(2));
      expect(playlist, hasLength(findJuzByNumber(2).ayahCount));

      // Al-Fatihah has none, Al-Baqarah has one.
      await audio.toggleJuz(findJuzByNumber(1));
      expect(playlist, hasLength(findJuzByNumber(1).ayahCount + 1));

      // Al-Anfal starts in juz 9, so juz 10 only reaches At-Tawbah.
      await audio.toggleJuz(findJuzByNumber(10));
      expect(playlist, hasLength(findJuzByNumber(10).ayahCount));
    });

    test('starting at a surah includes it, a later verse does not', () async {
      await audio.toggleJuz(juz30, startIndex: nazi);
      goToTrack(track!);
      expectPosition(nazi, isBismillah: true);

      await audio.toggleJuz(juz30, startIndex: nazi + 5, forceReload: true);
      goToTrack(track!);
      expectPosition(nazi + 5, isBismillah: false);
    });

    test('tapping another verse while it plays goes to that verse', () async {
      await audio.toggleJuz(juz30);
      await audio.playJuzFromVerse(juz30, nazi + 5);

      expectPosition(nazi + 5, isBismillah: false);
      expect(audio.current.isPlaying, isTrue);
    });

    test('changing reciter stays on the same verse', () async {
      await audio.toggleJuz(juz30);
      await audio.playJuzFromVerse(juz30, nazi + 5);

      await audio.onReciterChanged();
      goToTrack(track!);

      expectPosition(nazi + 5, isBismillah: false);
    });

    for (final (name, open) in [
      ('surah', () => audio.toggleSurah(findSurahByNumber(78))),
      ('juz', () => audio.toggleJuz(juz30)),
    ]) {
      test('changing reciter while a $name is paused stays paused', () async {
        await open();
        final services = GetIt.instance<AudioServices>();
        final player = audio.audioPlayer;
        when(() => player.playing).thenReturn(false);
        clearInteractions(services);

        await audio.onReciterChanged();

        verify(() => services.setPlaylistAudio(any())).called(1);
        verifyNever(() => services.play(audioName: any(named: 'audioName')));
        expect(audio.current.isPlaying, isFalse);
      });
    }

    group('with one audio file per surah', () {
      setUp(() {
        when(() =>
                quran.getSurah(any(), forPlayback: any(named: 'forPlayback')))
            .thenAnswer((call) async {
          final surah =
              findSurahByNumber(call.positionalArguments.first as int);
          return surah.copyWith(
            ayahs: [
              for (var i = 1; i <= surah.numberOfAyahs; i++)
                Ayah(
                  numberInSurah: i,
                  audio: 'https://example.com/${surah.number}.mp3',
                ),
            ],
          );
        });
      });

      test('each surah plays once', () async {
        await audio.toggleJuz(juz30);

        expect(
          playlist.cast<UriAudioSource>().map((source) => source.uri.path),
          [for (var number = 78; number <= 114; number++) '/$number.mp3'],
        );
        goToTrack(1);
        expectPosition(nazi, isBismillah: false);
      });

      test('starting at a verse plays its surah', () async {
        await audio.toggleJuz(juz30, startIndex: nazi + 5);
        expect(track, 1);
        expectPosition(nazi, isBismillah: false);
      });

      test('tapping a verse plays its surah and marks where it starts',
          () async {
        final reader =
            container.listen(juzReaderViewModelProvider(30), (_, __) {}).read();
        reader.setEntryIndexMap([for (var i = 0; i < 564; i++) i]);
        await audio.toggleJuz(juz30);

        for (final verse in [nazi + 5, nazi + 9]) {
          await reader.onAyahPlayPressed(juz30, verse);
          expect(track, 1);
          expect(reader.playingIndexNotifier.value, nazi);
        }
      });
    });

    testWidgets('the player bar starts from the current verse', (tester) async {
      when(() => quran.getSurahs(any())).thenAnswer(
        (call) async => [
          for (final number in call.positionalArguments.first as List<int>)
            await quran.getSurah(number),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: JuzQuranView(
              juz: juz30,
              initialSurahNumber: 79,
              initialAyahNumber: 6,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      final bar = tester.widget<BottomAudioControls>(
        find.byType(BottomAudioControls),
      );
      await bar.onTogglePlayPause();
      await tester.pump(const Duration(seconds: 1));

      expectPosition(nazi + 5, isBismillah: false);
    });

    for (final (name, reader, firstVerse) in [
      (
        'surah',
        QuranView(surah: findSurahByNumber(78), initialAyahNumber: 20),
        '/78/20.mp3',
      ),
      (
        'juz',
        JuzQuranView(juz: juz30, initialSurahNumber: 79, initialAyahNumber: 20),
        '/79/20.mp3',
      ),
    ]) {
      testWidgets('the Mushaf has a play button from the start, in a $name',
          (tester) async {
        when(() => quran.getSurahs(any())).thenAnswer(
          (call) async => [
            for (final number in call.positionalArguments.first as List<int>)
              await quran.getSurah(number),
          ],
        );
        await setQuranReaderViewModePreference(
          storage,
          QuranReaderViewMode.mushaf,
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: reader,
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.byType(AudioBarCollapsed), findsOneWidget);

        await tester.tap(find.byType(AudioPlayPauseButton));
        await tester.pump(const Duration(seconds: 1));

        expect((playlist[track!] as UriAudioSource).uri.path, firstVerse);
        expect(find.byType(AudioBarExpanded), findsOneWidget);
      });
    }

    for (final (name, reader, beginning, chosenVerse) in [
      (
        'surah',
        QuranView(surah: findSurahByNumber(78)),
        '/1/1.mp3',
        RegExp(r'/78/(\d+)\.mp3'),
      ),
      (
        'juz',
        JuzQuranView(juz: juz30),
        '/1/1.mp3',
        RegExp(r'/78/(\d+)\.mp3'),
      ),
    ]) {
      Future<void> openAndScroll(WidgetTester tester) async {
        when(() => quran.getSurahs(any())).thenAnswer(
          (call) async => [
            for (final number in call.positionalArguments.first as List<int>)
              await quran.getSurah(number),
          ],
        );
        await setQuranReaderViewModePreference(
          storage,
          QuranReaderViewMode.mushaf,
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: reader,
            ),
          ),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.dragFrom(const Offset(400, 420), const Offset(0, -350));
        await tester.pump(const Duration(seconds: 1));
      }

      String playing() => (playlist[track!] as UriAudioSource).uri.path;

      testWidgets('scrolling does not change where a $name starts',
          (tester) async {
        await openAndScroll(tester);
        await tester.tap(find.byType(AudioPlayPauseButton));
        await tester.pump(const Duration(seconds: 1));

        expect(playing(), beginning);

        // Nor does the verse it was closed at.
        goToTrack(9);
        await audio.stop();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byType(AudioPlayPauseButton));
        await tester.pump(const Duration(seconds: 1));

        expect(playing(), beginning);
      });

      testWidgets('the audio moving on keeps the selected words in a $name',
          (tester) async {
        tester.binding
            .handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await openAndScroll(tester);
        await tester.tap(find.byType(AudioPlayPauseButton));
        // The page goes back to the start.
        for (var i = 0; i < 3; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.longPressAt(const Offset(400, 300));
        await tester.pump(const Duration(seconds: 1));

        for (final next in [2, 3, 4]) {
          goToTrack(next);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Play from here'), findsOneWidget);
        }
      });

      testWidgets('"Play from here" plays the held verse in a $name',
          (tester) async {
        await openAndScroll(tester);
        await tester.longPressAt(const Offset(400, 300));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Play from here'));
        await tester.pump(const Duration(seconds: 1));

        final verse = int.parse(chosenVerse.firstMatch(playing())!.group(1)!);
        expect(verse, greaterThan(1));
        expect(find.text('Play from here'), findsNothing);
        expect(find.byType(AudioBarExpanded), findsOneWidget);
        expect(find.textContaining(': $verse'), findsWidgets);
      });
    }

    test('only the verses play when its audio is missing', () async {
      when(() => quran.getSurah(1, forPlayback: true))
          .thenThrow(Exception('offline'));

      await audio.toggleJuz(juz30);

      expect(playlist, hasLength(564));
      goToTrack(nazi);
      expectPosition(nazi, isBismillah: false);
    });
  });

  for (final mode in QuranReaderViewMode.values) {
    testWidgets('juz: ${mode.name} layout moves to it and highlights it',
        (tester) async {
      Finder highlighted() => find.byWidgetPredicate(
            (widget) =>
                widget is BismillahLine &&
                widget.current.value == widget.verseIndex,
          );
      Future<void> settle() async {
        for (var i = 0; i < 25; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      when(() => quran.getSurahs(any())).thenAnswer(
        (call) async => [
          for (final number in call.positionalArguments.first as List<int>)
            await quran.getSurah(number),
        ],
      );
      final juz = findJuzByNumber(30);
      await setQuranReaderViewModePreference(storage, mode);
      await audio.toggleJuz(juz);
      goToTrack(41);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: JuzQuranView(juz: juz),
          ),
        ),
      );

      // Opened during the second surah's bismillah.
      await settle();
      expect(highlighted().hitTestable(), findsOneWidget);

      goToTrack(42);
      await settle();
      expect(highlighted(), findsNothing);

      // The end of the second surah, then the third one's bismillah.
      goToTrack(87);
      await settle();
      expect(highlighted(), findsNothing);
      goToTrack(88);
      await settle();
      expect(highlighted().hitTestable(), findsOneWidget);
      expect(
        tester.widget<BismillahLine>(highlighted()).verseIndex,
        86,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('${mode.name} layout highlights it, and returns to it',
        (tester) async {
      await setQuranReaderViewModePreference(storage, mode);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: QuranView(surah: findSurahByNumber(78)),
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      bool isHighlighted() {
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(BismillahLine),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return (box.decoration as BoxDecoration).color != null;
      }

      await settle();
      expect(isHighlighted(), isFalse);

      await audio.toggleSurah(findSurahByNumber(78));
      await settle();
      expect(isHighlighted(), isTrue);

      goToTrack(1);
      await settle();
      expect(isHighlighted(), isFalse);

      goToTrack(30);
      await settle();
      expect(find.byType(BismillahLine).hitTestable(), findsNothing);

      goToTrack(0);
      await settle();
      expect(find.byType(BismillahLine).hitTestable(), findsOneWidget);
      expect(isHighlighted(), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
