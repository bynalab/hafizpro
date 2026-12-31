import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  setUpAll(() {
    registerFallbackValue(LoopMode.off);
    registerFallbackValue(Duration.zero);
  });

  late IStorageService storage;
  late StreamController<PlayerState> states;
  late StreamController<PlayerException> errors;
  late QuranViewModel reader;
  late AudioCenter audioCenter;

  setUp(() async {
    await setupTestStorage();
    storage = await openTestStorage();
    states = StreamController<PlayerState>.broadcast();
    addTearDown(states.close);
    errors = StreamController<PlayerException>.broadcast(sync: true);
    addTearDown(errors.close);

    final player = MockAudioPlayer();
    when(() => player.playerStateStream).thenAnswer((_) => states.stream);
    when(() => player.errorStream).thenAnswer((_) => errors.stream);
    when(() => player.currentIndexStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.playing).thenReturn(true);
    when(() => player.sequence).thenReturn(const []);
    when(() => player.seek(any(), index: any(named: 'index')))
        .thenAnswer((_) async {});
    when(() => player.setLoopMode(any())).thenAnswer((_) async {});

    final audio = MockAudioServices();
    when(() => audio.audioPlayer).thenReturn(player);
    when(() => audio.setPlaylistAudio(any())).thenAnswer((_) async {});
    when(() => audio.play(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});
    when(() => audio.pause(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});

    final quran = MockQuranRepository();
    when(() => quran.getSurah(any(), forPlayback: any(named: 'forPlayback')))
        .thenAnswer((call) async {
      final surah = findSurahByNumber(call.positionalArguments.first as int);
      return surah.copyWith(
        ayahs: [
          for (var i = 1; i <= surah.numberOfAyahs; i++)
            Ayah(numberInSurah: i, audio: 'https://example.com/$i.mp3'),
        ],
      );
    });

    GetIt.instance
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioServices>(audio);
    final container = ProviderContainer(
      overrides: [quranRepositoryProvider.overrideWithValue(quran)],
    );
    addTearDown(container.dispose);
    reader =
        container.listen(quranReaderViewModelProvider(2), (_, __) {}).read();
    audioCenter = container.read(audioCenterProvider.notifier);
    await reader.initialize(2);
    reader.initiateListeners();
  });

  tearDown(GetIt.instance.reset);

  Future<void> finishPlaying() async {
    states.add(PlayerState(false, ProcessingState.completed));
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  test('audio counts as stalled only after waiting a moment', () async {
    Future<void> report(ProcessingState state, int milliseconds) async {
      states.add(PlayerState(true, state));
      await Future<void>.delayed(Duration(milliseconds: milliseconds));
    }

    await report(ProcessingState.buffering, 100);
    expect(audioCenter.current.isStalled, isFalse);
    await report(ProcessingState.ready, 600);
    expect(audioCenter.current.isStalled, isFalse);

    await report(ProcessingState.buffering, 600);
    expect(audioCenter.current.isStalled, isTrue);
    await report(ProcessingState.ready, 10);
    expect(audioCenter.current.isStalled, isFalse);
  });

  test('audio that fails is paused, so it can be started again', () {
    errors.add(PlayerException(0, 'timeout', 0));

    verify(() => GetIt.instance<AudioServices>()
        .pause(audioName: any(named: 'audioName'))).called(1);
  });

  test('a surah that plays to its end counts as listened, and the next starts',
      () async {
    await audioCenter.toggleSurah(reader.surah!);
    await finishPlaying();

    expect(storage.getInt('surahs_listened'), 1);
    expect(audioCenter.current.currentSurahNumber, 3);
  });

  test('repeating a few verses marks nothing and is not a finished surah',
      () async {
    await audioCenter.playRepeatingAyahs(reader.surah!, 99, 101);
    reader.playingIndexNotifier.value = 101;
    await finishPlaying();

    expect(storage.getSurahReadCount(2), 0);
    expect(storage.getInt('surahs_listened'), isNull);
  });

  test('a range from verse 1 is shown, and the surah goes on after it',
      () async {
    await audioCenter.playRepeatingAyahs(reader.surah!, 0, 2);
    expect(audioCenter.current.repeatRange, (start: 1, end: 3));

    await finishPlaying();
    expect(audioCenter.current.repeatRange, isNull);
    expect(audioCenter.current.currentSurahNumber, 2);
  });

  test('playing a verse outside a repeat ends it', () async {
    await audioCenter.playRepeatingAyahs(reader.surah!, 0, 1);
    await reader.playFrom(1);
    expect(audioCenter.current.repeatRange, (start: 1, end: 2));

    await reader.playFrom(15);
    expect(audioCenter.current.repeatRange, isNull);
    expect(audioCenter.current.currentSurahNumber, 2);
    final player = audioCenter.audioPlayer;
    verify(() => player.seek(Duration.zero, index: 15)).called(1);
  });

  test('a test hides the surah that was open, and closing it brings it back',
      () async {
    final services = GetIt.instance<AudioServices>();
    final player = audioCenter.audioPlayer;
    when(() => player.currentIndex).thenReturn(5);
    when(() => player.position).thenReturn(const Duration(seconds: 4));
    when(() => services.stop(trackEvent: false)).thenAnswer((_) async {});
    when(() => services.seek(any(), index: any(named: 'index')))
        .thenAnswer((_) async {});
    await audioCenter.toggleSurah(reader.surah!);

    audioCenter.beginTestSession();
    expect(audioCenter.current.hasOpenPlayer, isFalse);

    await audioCenter.endTestSession();
    expect(audioCenter.current.currentSurahNumber, 2);
    expect(audioCenter.current.isPlaying, isFalse);
    verify(() => services.seek(const Duration(seconds: 4), index: 5)).called(1);
  });
}
