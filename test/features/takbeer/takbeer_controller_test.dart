import 'dart:async';

import 'package:hafiz_test/services/audio_state.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/features/takbeer/presentation/controllers/takbeer_controller.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

class MockQuranRepository extends Mock implements QuranRepository {}

class TakbeerAudioServices extends Mock implements AudioServices {
  @override
  bool isTakbeerActive = false;
}

void main() {
  final surah = findSurahByNumber(114).copyWith(
    ayahs: [
      for (var i = 1; i <= 6; i++)
        Ayah(numberInSurah: i, audio: 'https://example.com/$i.mp3'),
    ],
  );

  late StreamController<PlayerState> states;
  late TakbeerAudioServices services;
  late MockAudioPlayer player;
  late ProviderContainer container;

  setUp(() async {
    await GetIt.instance.reset();
    states = StreamController.broadcast(sync: true);
    addTearDown(states.close);
    player = MockAudioPlayer();
    when(() => player.playerStateStream).thenAnswer((_) => states.stream);
    when(() => player.errorStream).thenAnswer((_) => const Stream.empty());
    when(() => player.sequenceStateStream)
        .thenAnswer((_) => const Stream.empty());
    services = TakbeerAudioServices();
    when(() => services.audioPlayer).thenReturn(player);
    when(services.stopTakbeer).thenAnswer((_) async {});
    GetIt.instance.registerSingleton<AudioServices>(services);

    container = ProviderContainer();
    addTearDown(container.dispose);
  });

  tearDown(GetIt.instance.reset);

  void report(PlayerState state) {
    when(() => player.playerState).thenReturn(state);
    states.add(state);
  }

  test('follows the player only while the Takbeer is loaded', () {
    container.listen(takbeerProvider, (_, __) {});

    report(PlayerState(true, ProcessingState.ready));
    expect(container.read(takbeerProvider).isPlaying, isFalse);

    services.isTakbeerActive = true;
    report(PlayerState(true, ProcessingState.buffering));
    expect(container.read(takbeerProvider), (isPlaying: true, isLoading: true));
    report(PlayerState(true, ProcessingState.ready));
    expect(
      container.read(takbeerProvider),
      (isPlaying: true, isLoading: false),
    );
  });

  test('tapping it while it plays stops it', () async {
    services.isTakbeerActive = true;
    when(() => player.playerState)
        .thenReturn(PlayerState(true, ProcessingState.ready));

    await container.read(takbeerProvider.notifier).toggle();

    verify(services.stopTakbeer).called(1);
  });

  test('the surah player ignores the Takbeer', () {
    container.listen(audioCenterProvider, (_, __) {});

    services.isTakbeerActive = true;
    report(PlayerState(true, ProcessingState.ready));

    expect(container.read(audioCenterProvider).isPlaying, isFalse);
    verifyNever(services.stopTakbeer);
  });

  test('the surah it interrupted resumes, with its player bar', () async {
    registerFallbackValue(Duration.zero);
    final quran = MockQuranRepository();
    when(() => quran.getSurah(any(), forPlayback: any(named: 'forPlayback')))
        .thenAnswer((_) async => surah);
    when(() => player.currentIndex).thenReturn(3);
    when(() => player.position).thenReturn(const Duration(seconds: 7));
    when(() => player.seek(any(), index: any(named: 'index')))
        .thenAnswer((_) async {});
    when(() => services.setPlaylistAudio(any())).thenAnswer((_) async {});
    when(() => services.seek(any(), index: any(named: 'index')))
        .thenAnswer((_) async {});
    when(() => services.play(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});
    when(() => services.pause(audioName: any(named: 'audioName')))
        .thenAnswer((_) async {});
    final container = ProviderContainer(
      overrides: [quranRepositoryProvider.overrideWithValue(quran)],
    );
    addTearDown(container.dispose);
    final audio = container.read(audioCenterProvider.notifier);
    await audio.toggleSurah(surah);

    audio.saveStateForTakbeer();
    expect(audio.current.hasOpenPlayer, isFalse);
    expect(audio.current.uiState, AudioPlayerUiState.hidden);

    await audio.toggleSurah(surah);
    verify(() => services.seek(const Duration(seconds: 7), index: 3)).called(1);
    expect(audio.current.isPlaying, isTrue);
    expect(audio.current.uiState, AudioPlayerUiState.expanded);
  });
}
