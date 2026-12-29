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
  }) {
    // The bismillah and a verse are never current together.
    playingIndexNotifier.addListener(() {
      if (playingIndexNotifier.value != null) {
        currentBismillahNotifier.value = null;
      }
    });
  }

  final int juzNumber;
  final AudioCenter audioCenter;

  final itemScrollController = ItemScrollController();
  final itemPositionsListener = ItemPositionsListener.create();

  bool _isDisposed = false;

  /// The current verse. Null while a bismillah is current.
  final playingIndexNotifier = ValueNotifier<int?>(null);

  /// The verse that the current bismillah comes before.
  final currentBismillahNotifier = ValueNotifier<int?>(null);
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

  void showPosition(
    JuzPosition? position, {
    required bool animated,
    required bool scrollList,
  }) {
    if (position == null) {
      currentBismillahNotifier.value = null;
      return;
    }

    final (verseIndex: idx, :isBismillah) = position;
    if (_globalAyahIndexToEntryIndex.isEmpty) return;
    if (idx < 0 || idx >= _globalAyahIndexToEntryIndex.length) return;

    if (isBismillah) {
      playingIndexNotifier.value = null;
      currentBismillahNotifier.value = idx;
    } else {
      playingIndexNotifier.value = idx;
    }

    if (!scrollList) return;

    // The bismillah is the row above its verse.
    final entryIndex =
        _globalAyahIndexToEntryIndex[idx] - (isBismillah ? 1 : 0);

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

  JuzPosition? initialPosition({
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
    if (fromArgs != null) return (verseIndex: fromArgs, isBismillah: false);

    if (audioCenter.isCurrentJuz(juzNumber)) {
      return audioCenter.juzPositionNotifier.value;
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
    await audioCenter.playJuzFromVerse(juz, globalIndex);
    if (_isDisposed) return;

    // One file per surah plays from the surah's start, not from the verse.
    final position = audioCenter.juzPositionNotifier.value;
    if (position != null && position.verseIndex != globalIndex) {
      showPosition(position, animated: true, scrollList: true);
    }
  }

  void dispose() {
    _isDisposed = true;
    _playerStateSub?.cancel();
    playingIndexNotifier.dispose();
    currentBismillahNotifier.dispose();
    isPlayingNotifier.dispose();
  }
}
