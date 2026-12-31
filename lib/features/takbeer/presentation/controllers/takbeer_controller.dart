import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

typedef TakbeerState = ({bool isPlaying, bool isLoading});

final takbeerProvider =
    NotifierProvider<TakbeerController, TakbeerState>(TakbeerController.new);

/// Shared by the card and the screen. The Takbeer keeps playing after the
/// screen closes.
class TakbeerController extends Notifier<TakbeerState> {
  static final _url = Uri.parse(
    'https://endless-devotion-player.lovable.app/audio/takbeer.m4a',
  );

  late final _audio = getIt<AudioServices>();

  AudioPlayer get _player => _audio.audioPlayer;

  @override
  TakbeerState build() {
    final subscriptions = [
      _player.playerStateStream.listen((_) => state = _fromPlayer()),
      _player.sequenceStateStream.listen((_) => state = _fromPlayer()),
    ];
    ref.onDispose(() {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    });

    return _fromPlayer();
  }

  TakbeerState _fromPlayer() {
    if (!_audio.isTakbeerActive) return (isPlaying: false, isLoading: false);

    final PlayerState(:playing, :processingState) = _player.playerState;
    return (
      isPlaying: playing && processingState != ProcessingState.completed,
      isLoading: processingState == ProcessingState.loading ||
          processingState == ProcessingState.buffering,
    );
  }

  Future<void> toggle() async {
    if (state.isLoading) return;
    if (state.isPlaying) return _audio.stopTakbeer();

    state = (isPlaying: false, isLoading: true);
    // The surah that was playing continues from here when it's played again.
    ref.read(audioCenterProvider.notifier).saveStateForTakbeer();

    const tag = MediaItem(
      id: AudioServices.takbeerId,
      title: 'Takbeer — Allahu Akbar',
      artist: 'Hafiz Pro',
    );

    try {
      await _player.stop();
      await _player.setLoopMode(LoopMode.one);
      await _player.setAudioSource(
        kIsWeb
            ? AudioSource.uri(_url, tag: tag)
            // ignore: experimental_member_use
            : LockCachingAudioSource(_url, tag: tag),
      );
      await _player.play();
    } catch (e) {
      debugPrint('[TakbeerController] $e');
      AppMessenger.showSnackBar('Error launching Takbeer: $e');
    } finally {
      state = _fromPlayer();
    }
  }
}
