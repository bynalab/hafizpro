import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

const kTakbeerAudioUrl =
    'https://endless-devotion-player.lovable.app/audio/takbeer.m4a';

/// Singleton, so the card and the screen share the same player.
class TakbeerAudioService extends ChangeNotifier {
  TakbeerAudioService._() {
    final p = AudioServices().audioPlayer;
    _stateSub = p.playerStateStream.listen((_) => _updateState());
    _sequenceSub = p.sequenceStateStream.listen((_) => _updateState());
  }

  static final TakbeerAudioService instance = TakbeerAudioService._();

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<SequenceState?>? _sequenceSub;
  bool isLoading = false;
  bool isPlaying = false;

  AudioPlayer get player => AudioServices().audioPlayer;

  bool get isTakbeerActive {
    final seq = player.sequenceState;
    final current = seq.currentSource;
    if (current == null) return false;
    final tag = current.tag;
    return tag is MediaItem && tag.id == 'takbeer';
  }

  void _updateState() {
    final state = player.playerState;
    final active = isTakbeerActive;

    final buffering = active &&
        (state.processingState == ProcessingState.buffering ||
            state.processingState == ProcessingState.loading);
    final playing = active &&
        state.playing &&
        state.processingState != ProcessingState.completed;

    if (isLoading != buffering || isPlaying != playing) {
      isLoading = buffering;
      isPlaying = playing;
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (isTakbeerActive) {
      await AudioServices().stop(trackEvent: false);
    }
  }

  Future<void> toggle(AudioCenter audioCenter) async {
    if (isLoading) return;

    if (isTakbeerActive && player.playing) {
      await pause();
      return;
    }

    isLoading = true;
    notifyListeners();

    try {
      // Deactivate normal Quran recitation states in AudioCenter and save state for resumption
      audioCenter.saveStateForTakbeer();

      const tag = MediaItem(
        id: 'takbeer',
        title: 'Takbeer — Allahu Akbar',
        artist: 'Hafiz Pro',
      );
      final AudioSource src = kIsWeb
          ? AudioSource.uri(Uri.parse(kTakbeerAudioUrl), tag: tag)
          // ignore: experimental_member_use
          : LockCachingAudioSource(Uri.parse(kTakbeerAudioUrl), tag: tag);

      await player.stop();
      await player.setLoopMode(LoopMode.one);
      await player.setAudioSource(src);
      await player.play();
    } catch (e) {
      debugPrint('[TakbeerAudioService] $e');
      AppMessenger.showSnackBar('Error launching Takbeer: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _sequenceSub?.cancel();
    super.dispose();
  }
}
