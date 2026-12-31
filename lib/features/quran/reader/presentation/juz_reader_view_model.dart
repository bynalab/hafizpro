import 'dart:async';

import 'package:hafiz_test/services/audio_state.dart';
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

  List<int> _globalAyahIndexToEntryIndex = const [];

  AudioPlayer get audioPlayer => audioCenter.audioPlayer;

  void setEntryIndexMap(List<int> globalAyahIndexToEntryIndex) {
    _globalAyahIndexToEntryIndex = globalAyahIndexToEntryIndex;
  }

  void showPosition(
    JuzPosition? position, {
    required bool animated,
    required bool scrollList,
  }) {
    if (position == null) {
      playingIndexNotifier.value = null;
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

    if (audioCenter.current.isCurrentJuz(juzNumber)) {
      return audioCenter.current.juzPosition;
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

  /// Starts at the highlighted verse if there is one, otherwise at the start of
  /// the juz.
  Future<void> togglePlayPause(JuzModel juz) async {
    final verse = playingIndexNotifier.value;

    // Paused at one verse, then opened at another.
    if (!audioPlayer.playing &&
        verse != null &&
        audioCenter.current.isCurrentJuz(juzNumber) &&
        !audioCenter.isAtJuzVerse(verse)) {
      return playFrom(juz, verse);
    }

    await audioCenter.toggleJuz(juz, startIndex: verse ?? 0);
  }

  Future<void> onAyahPlayPressed(JuzModel juz, int globalIndex) async {
    if (globalIndex < 0) return;

    final current = playingIndexNotifier.value;

    if (current == globalIndex &&
        audioCenter.current.playbackOwner == PlaybackOwner.juz) {
      return audioPlayer.playing ? audioPlayer.pause() : audioPlayer.play();
    }

    await playFrom(juz, globalIndex);
  }

  /// Plays a verse and carries on to the next ones.
  Future<void> playFrom(JuzModel juz, int globalIndex) async {
    playingIndexNotifier.value = globalIndex;
    if (globalIndex >= _globalAyahIndexToEntryIndex.length) return;

    await audioCenter.playJuzFromVerse(juz, globalIndex);
    if (_isDisposed) return;

    // One file per surah plays from the surah's start, not from the verse.
    final position = audioCenter.current.juzPosition;
    if (position != null && position.verseIndex != globalIndex) {
      showPosition(position, animated: true, scrollList: true);
    }
  }

  void dispose() {
    _isDisposed = true;
    playingIndexNotifier.dispose();
    currentBismillahNotifier.dispose();
  }
}
