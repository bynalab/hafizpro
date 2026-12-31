import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/current_verse_notifier.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class QuranViewModel {
  final AudioCenter audioCenter;
  final QuranRepository quran;

  final itemScrollController = ItemScrollController();
  final itemPositionsListener = ItemPositionsListener.create();

  QuranViewModel({
    required this.audioCenter,
    required this.quran,
  }) {
    // The bismillah and a verse are never current together.
    playingIndexNotifier.addListener(() {
      if (playingIndexNotifier.value != null) {
        currentBismillahNotifier.value = null;
      }
    });
  }

  Surah? surah;
  bool isLoading = true;
  bool hasError = false;
  String error = '';
  bool isPlaylist = false;

  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;
  bool _wasAudioLoading = false;

  /// The current verse. Null while the bismillah before verse 1 is current.
  final playingIndexNotifier = CurrentVerseNotifier();

  /// 0 while the bismillah before verse 1 is current, otherwise null.
  final currentBismillahNotifier = ValueNotifier<int?>(null);
  final isPlayingNotifier = ValueNotifier<bool>(false);

  static const Set<int> _noBismillahPreSurahs = {1, 9};

  bool shouldShowBismillah(int? surahNumber) {
    if (surahNumber == null) return false;
    return !_noBismillahPreSurahs.contains(surahNumber);
  }

  int get _bismillahListOffset => shouldShowBismillah(surah?.number) ? 1 : 0;

  AudioPlayer get audioPlayer => audioCenter.audioPlayer;

  Future<void> initialize(int surahNumber, {bool showLoading = true}) async {
    try {
      if (showLoading) isLoading = true;
      surah = await quran.getSurah(surahNumber);
      if (surah?.ayahs.isEmpty ?? true) {
        throw Exception('Surah $surahNumber has no ayahs');
      }

      // Only reflect existing playback state if the currently playing surah
      // matches the surah being viewed.
      if (audioCenter.isCurrentSurah(surahNumber)) {
        if (audioCenter.isLoading) {
          isPlaylist = true;
          _showSurahStart();
          isPlayingNotifier.value = false;
        } else {
          final seqLen = audioPlayer.sequence.length;
          isPlaylist = seqLen > 1;

          isPlayingNotifier.value = audioPlayer.playing;

          if (isPlaylist) {
            final idx = audioPlayer.currentIndex;
            if (idx != null) {
              final mapped = idx - audioCenter.readingPlaylistIndexOffset;
              if (mapped >= 0) {
                playingIndexNotifier.value = mapped;
              } else {
                _showBismillah();
              }
            }
          }
        }
      } else {
        isPlaylist = false;
        isPlayingNotifier.value = false;
      }

      hasError = false;
      error = '';
    } catch (e) {
      debugPrint('Error loading surah: $e');
      hasError = true;
      error = e.toString();
    } finally {
      isLoading = false;
    }
  }

  void _showBismillah() {
    playingIndexNotifier.value = null;
    currentBismillahNotifier.value = 0;
  }

  /// Shows what is heard first when the surah plays from its start.
  void _showSurahStart() {
    final startsWithBismillah =
        shouldShowBismillah(surah?.number) && surah?.isSurahLevelAudio == false;
    if (startsWithBismillah) {
      _showBismillah();
    } else {
      playingIndexNotifier.value = 0;
    }
  }

  void _onAudioCenterChanged() {
    final wasLoading = _wasAudioLoading;
    _wasAudioLoading = audioCenter.isLoading;

    final number = surah?.number;
    if (number == null || !audioCenter.isCurrentSurah(number)) {
      currentBismillahNotifier.value = null;
      return;
    }

    // Track changes are ignored while loading, so catch up once it is done.
    if (!wasLoading || audioCenter.isLoading) return;
    if (audioCenter.isAtBismillah) {
      _showBismillah();
    } else if (currentBismillahNotifier.value != null) {
      // The bismillah audio wasn't available.
      playingIndexNotifier.value = 0;
    }
  }

  void initiateListeners() {
    _wasAudioLoading = audioCenter.isLoading;
    audioCenter.addListener(_onAudioCenterChanged);

    _playerStateSub = audioPlayer.playerStateStream.listen((state) {
      final currentSurah = surah;
      if (currentSurah == null) return;

      final matches = audioCenter.isCurrentSurah(currentSurah.number);
      if (!matches) {
        if (isPlayingNotifier.value != false) {
          isPlayingNotifier.value = false;
        }
        return;
      }

      isPlayingNotifier.value = state.playing;

      if (state.playing && state.processingState == ProcessingState.ready) {
        AnalyticsService.trackAudioStart(
          currentSurah.englishName,
          surahName: currentSurah.englishName,
          isPlaylist: isPlaylist,
        );
      }

      if (state.processingState == ProcessingState.completed) {
        isPlayingNotifier.value = false;
        isPlaylist = false;
      }
    });

    _currentIndexSub = audioPlayer.currentIndexStream.listen((index) {
      final currentSurah = surah;
      if (currentSurah == null) return;

      final matches = audioCenter.isCurrentSurah(currentSurah.number);
      if (!matches) {
        if (playingIndexNotifier.value != null) {
          playingIndexNotifier.value = null;
        }
        currentBismillahNotifier.value = null;
        return;
      }

      if (audioCenter.isLoading) return;

      if (index == null) return;

      // When this view is opened via auto-advance, `initialize()` may run
      // before the playlist is set on the AudioPlayer. In that case `isPlaylist`
      // would be false and we'd miss the first index emission (typically 0).
      // Derive playlist state from the current sequence length.
      isPlaylist = audioPlayer.sequence.length > 1;

      if (isPlaylist) {
        final mapped = index - audioCenter.readingPlaylistIndexOffset;
        if (mapped < 0) {
          _showBismillah();
          return;
        }
        playingIndexNotifier.value = mapped;
        scrollToVerse(mapped);
      }
    });
  }

  Future<void> _togglePlayback() async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    if (isPlayingNotifier.value) {
      await audioPlayer.pause();
    } else {
      // Use AudioCenter so global state (dashboard) stays in sync.
      await audioCenter.toggleSurah(currentSurah);
    }
  }

  Future<void> togglePlayPause() async {
    if (!isPlaylist) {
      await _initializePlaylist();

      return;
    }

    _togglePlayback();
  }

  Future<void> _initializePlaylist() async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    AnalyticsService.trackAudioStart(
      currentSurah.englishName,
      surahName: currentSurah.englishName,
      isPlaylist: isPlaylist,
    );

    isPlaylist = true;
    _showSurahStart();

    await audioCenter.toggleSurah(currentSurah, startIndex: 0);
  }

  void scrollToVerse(int? index, {bool isAnimated = true}) {
    if (index == null) return;

    _scrollToRow(index + _bismillahListOffset, isAnimated: isAnimated);
  }

  /// The verse at a list row. The rows before and after the verses count as the
  /// nearest verse.
  int verseAtRow(int row) =>
      (row - _bismillahListOffset).clamp(0, surah!.ayahs.length - 1);

  void scrollToBismillah() => _scrollToRow(0, isAnimated: true);

  void _scrollToRow(int targetIndex, {required bool isAnimated}) {
    if (!itemScrollController.isAttached) return;

    if (isAnimated) {
      itemScrollController.scrollTo(
        index: targetIndex,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: 0.10,
      );
    } else {
      itemScrollController.jumpTo(
        index: targetIndex,
        alignment: 0.10,
      );
    }
  }

  void onAyahControlPressed(int index) async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    // If the tapped ayah is already playing, toggle pause/play.
    if (playingIndexNotifier.value == index && isPlaylist) {
      if (isPlayingNotifier.value) {
        await audioPlayer.pause();
      } else {
        await audioPlayer.play();
      }
      return;
    }

    // Card tap should behave like "play from here" (continue to next verse),
    // not "play one verse then stop/auto-advance".
    isPlaylist = true;
    playingIndexNotifier.value = index;
    await audioCenter.playFromAyahIndex(currentSurah, index);
  }

  void dispose() {
    audioCenter.removeListener(_onAudioCenterChanged);
    _playerStateSub?.cancel();
    _currentIndexSub?.cancel();
  }

  bool get isPlayingPlaylist => isPlaylist && isPlayingNotifier.value;
}
