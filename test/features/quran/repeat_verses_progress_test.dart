import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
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

  setUp(setupTestStorage);
  tearDown(GetIt.instance.reset);

  test('repeating a few verses does not mark the ones before as read',
      () async {
    final storage = await openTestStorage();
    final states = StreamController<PlayerState>.broadcast();
    addTearDown(states.close);

    final player = MockAudioPlayer();
    when(() => player.playerStateStream).thenAnswer((_) => states.stream);
    when(() => player.currentIndexStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.playing).thenReturn(true);
    when(() => player.seek(any(), index: any(named: 'index')))
        .thenAnswer((_) async {});
    when(() => player.setLoopMode(any())).thenAnswer((_) async {});

    final audio = MockAudioServices();
    when(() => audio.audioPlayer).thenReturn(player);
    when(() => audio.setPlaylistAudio(any())).thenAnswer((_) async {});
    when(() => audio.play(audioName: any(named: 'audioName')))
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
    final reader =
        container.listen(quranReaderViewModelProvider(2), (_, __) {}).read();
    await reader.initialize(2);
    reader.initiateListeners();

    await container
        .read(audioCenterProvider)
        .playRepeatingAyahs(reader.surah!, 99, 101);
    reader.playingIndexNotifier.value = 101;
    states.add(PlayerState(false, ProcessingState.completed));
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(storage.getSurahReadCount(2), 0);
  });
}
