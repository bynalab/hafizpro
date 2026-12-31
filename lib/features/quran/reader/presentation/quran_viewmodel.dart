import 'dart:async';

import 'package:hafiz_test/services/audio_state.dart';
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

  /// The current verse. Null while the bismillah before verse 1 is current.
  final playingIndexNotifier = CurrentVerseNotifier();

  /// 0 while the bismillah before verse 1 is current, otherwise null.
  final currentBismillahNotifier = ValueNotifier<int?>(null);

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
      if (audioCenter.current.isCurrentSurah(surahNumber)) {
        if (audioCenter.current.isLoading) {
          isPlaylist = true;
          _showSurahStart();
        } else {
          final seqLen = audioPlayer.sequence.length;
          isPlaylist = seqLen > 1;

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

  void onAudioChanged(AudioState? previous, AudioState audio) {
    final number = surah?.number;
    if (number == null || !audio.isCurrentSurah(number)) {
      currentBismillahNotifier.value = null;
      if (number != null && previous?.isCurrentSurah(number) == true) {
        isPlaylist = false;
        // Keep the verse when it only failed to load, to try again from there.
        if (!previous!.isLoading) playingIndexNotifier.value = null;
      }
      return;
    }

    // Track changes are ignored while loading, so catch up once it is done:
    // after going back to this surah, or when a bismillah was added or missing.
    if (previous?.isLoading != true || audio.isLoading) return;
    final track = audioPlayer.currentIndex ?? 0;
    final isAtBismillah = track < audioCenter.readingPlaylistIndexOffset;
    if (!isPlaylist ||
        isAtBismillah ||
        currentBismillahNotifier.value != null) {
      _showTrack(track);
    }
  }

  void _showTrack(int track) {
    isPlaylist = audioPlayer.sequence.length > 1;
    if (!isPlaylist) return;

    final verse = track - audioCenter.readingPlaylistIndexOffset;
    if (verse < 0) return _showBismillah();

    playingIndexNotifier.value = verse;
    scrollToVerse(verse);
  }

  void initiateListeners() {
    _playerStateSub = audioPlayer.playerStateStream.listen((state) {
      final currentSurah = surah;
      if (currentSurah == null) return;

      final matches = audioCenter.current.isCurrentSurah(currentSurah.number);
      if (!matches) return;

      if (state.playing && state.processingState == ProcessingState.ready) {
        AnalyticsService.trackAudioStart(
          currentSurah.englishName,
          surahName: currentSurah.englishName,
          isPlaylist: isPlaylist,
        );
      }

      if (state.processingState == ProcessingState.completed) {
        isPlaylist = false;
      }
    });

    _currentIndexSub = audioPlayer.currentIndexStream.listen((index) {
      final currentSurah = surah;
      if (currentSurah == null) return;

      final matches = audioCenter.current.isCurrentSurah(currentSurah.number);
      if (!matches || audioCenter.current.isLoading || index == null) return;

      // When this view is opened via auto-advance, `initialize()` may run
      // before the playlist is set on the AudioPlayer. In that case `isPlaylist`
      // would be false and we'd miss the first index emission (typically 0).
      // Derive playlist state from the current sequence length.
      _showTrack(index);
    });
  }

  /// Starts at the highlighted verse if there is one, otherwise at the start of
  /// the surah.
  Future<void> togglePlayPause() async {
    final verse = playingIndexNotifier.value;
    if (!isPlaylist) return _initializePlaylist(verse ?? 0);

    // Paused at one verse, then opened at another.
    final playerVerse = (audioPlayer.currentIndex ?? 0) -
        audioCenter.readingPlaylistIndexOffset;
    if (!audioPlayer.playing && verse != null && verse != playerVerse) {
      return playFrom(verse);
    }

    if (surah case final surah?) await audioCenter.toggleSurah(surah);
  }

  Future<void> _initializePlaylist(int startIndex) async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    AnalyticsService.trackAudioStart(
      currentSurah.englishName,
      surahName: currentSurah.englishName,
      isPlaylist: isPlaylist,
    );

    isPlaylist = true;
    if (startIndex == 0 || currentSurah.isSurahLevelAudio) {
      _showSurahStart();
    } else {
      playingIndexNotifier.value = startIndex;
    }

    await audioCenter.toggleSurah(currentSurah, startIndex: startIndex);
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

  Future<void> onAyahControlPressed(int index) async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    // If the tapped ayah is already playing, toggle pause/play.
    if (playingIndexNotifier.value == index &&
        isPlaylist &&
        audioCenter.current.isCurrentSurah(currentSurah.number)) {
      return audioPlayer.playing ? audioPlayer.pause() : audioPlayer.play();
    }

    await playFrom(index);
  }

  /// Plays a verse and carries on to the next ones.
  Future<void> playFrom(int index) async {
    final currentSurah = surah;
    if (currentSurah == null) return;

    isPlaylist = true;
    playingIndexNotifier.value = index;
    await audioCenter.playFromAyahIndex(currentSurah, index);
  }

  void dispose() {
    _playerStateSub?.cancel();
    _currentIndexSub?.cancel();
  }
}
