import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// Playback + scroll coordination for [JuzQuranView], aligned with [QuranViewModel].
class JuzReaderViewModel {
  JuzReaderViewModel({
    required this.juzNumber,
    required this.audioCenter,
  });

  final int juzNumber;
  final AudioCenter audioCenter;

  final itemScrollController = ItemScrollController();
  final itemPositionsListener = ItemPositionsListener.create();

  final playingIndexNotifier = ValueNotifier<int?>(null);
  final isPlayingNotifier = ValueNotifier<bool>(false);

  List<int> _globalAyahIndexToEntryIndex = const [];

  StreamSubscription<PlayerState>? _playerStateSub;

  AudioPlayer get audioPlayer => audioCenter.audioPlayer;

  void setEntryIndexMap(List<int> globalAyahIndexToEntryIndex) {
    _globalAyahIndexToEntryIndex = globalAyahIndexToEntryIndex;
  }

  void initiateListeners() {
    _playerStateSub = audioPlayer.playerStateStream.listen((state) {
      if (!audioCenter.isCurrentJuz(juzNumber)) {
        if (isPlayingNotifier.value != false) {
          isPlayingNotifier.value = false;
        }
        return;
      }
      isPlayingNotifier.value = state.playing;
    });
  }

  void scrollToGlobalIndex(
    int? idx, {
    required bool animated,
    required bool scrollList,
  }) {
    if (idx == null) return;
    if (_globalAyahIndexToEntryIndex.isEmpty) return;
    if (idx < 0 || idx >= _globalAyahIndexToEntryIndex.length) return;

    playingIndexNotifier.value = idx;

    if (!scrollList) return;

    final entryIndex = _globalAyahIndexToEntryIndex[idx];

    if (!itemScrollController.isAttached) return;

    if (animated) {
      itemScrollController.scrollTo(
        index: entryIndex,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: 0.10,
      );
    } else {
      itemScrollController.jumpTo(index: entryIndex, alignment: 0.10);
    }
  }

  int? initialPlayingIndex({
    int? initialAyahIndex,
    int? initialSurahNumber,
    int? initialAyahNumber,
    required List<JuzAyah> ayahs,
  }) {
    final fromArgs = resolveInitialPlayingIndexFromArgs(
      initialAyahIndex: initialAyahIndex,
      initialSurahNumber: initialSurahNumber,
      initialAyahNumber: initialAyahNumber,
      ayahs: ayahs,
    );
    if (fromArgs != null) return fromArgs;

    if (audioCenter.isCurrentJuz(juzNumber)) {
      return audioCenter.juzPlayingIndexNotifier.value ??
          audioPlayer.currentIndex;
    }

    return null;
  }

  /// Pure lookup for deep links / launch args (unit-testable).
  static int? resolveInitialPlayingIndexFromArgs({
    int? initialAyahIndex,
    int? initialSurahNumber,
    int? initialAyahNumber,
    required List<JuzAyah> ayahs,
  }) {
    if (initialAyahIndex != null) return initialAyahIndex;

    if (initialSurahNumber != null && initialAyahNumber != null) {
      for (final entry in ayahs) {
        if (entry.surah.number == initialSurahNumber &&
            entry.ayah.numberInSurah == initialAyahNumber) {
          return entry.index;
        }
      }
    }

    return null;
  }

  Future<void> onAyahPlayPressed(JuzModel juz, int globalIndex) async {
    if (globalIndex < 0) return;

    final current = playingIndexNotifier.value;

    if (current == globalIndex &&
        audioCenter.playbackOwner == PlaybackOwner.juz) {
      if (audioPlayer.playing) {
        await audioPlayer.pause();
        isPlayingNotifier.value = false;
      } else {
        await audioPlayer.play();
        isPlayingNotifier.value = true;
      }
      return;
    }

    playingIndexNotifier.value = globalIndex;
    if (globalIndex >= _globalAyahIndexToEntryIndex.length) return;

    isPlayingNotifier.value = true;
    await audioCenter.toggleJuz(juz, startIndex: globalIndex);
  }

  void dispose() {
    _playerStateSub?.cancel();
    playingIndexNotifier.dispose();
    isPlayingNotifier.dispose();
  }
}
