import 'package:flutter/foundation.dart';

enum PlaybackOwner { reading, test, juz }

enum AudioPlayerUiState { hidden, collapsed, expanded }

/// Where a juz is playing: a verse, counted from the start of the juz, or the
/// bismillah before it.
typedef JuzPosition = ({int verseIndex, bool isBismillah});

/// 1-based verse numbers.
typedef VerseRange = ({int start, int end});

/// What the app is playing, as shown on screen.
@immutable
class AudioState {
  const AudioState({
    this.playbackOwner = PlaybackOwner.reading,
    this.uiState = AudioPlayerUiState.hidden,
    this.currentSurahNumber,
    this.currentSurahName,
    this.currentJuzNumber,
    this.juzPosition,
    this.repeatRange,
    this.isPlaying = false,
    this.isLoading = false,
    this.isStalled = false,
  });

  final PlaybackOwner playbackOwner;
  final AudioPlayerUiState uiState;
  final int? currentSurahNumber;
  final String? currentSurahName;
  final int? currentJuzNumber;
  final JuzPosition? juzPosition;

  /// The verses being repeated, when only some of a surah is.
  final VerseRange? repeatRange;
  final bool isPlaying;
  final bool isLoading;

  /// Whether playing audio has stopped to wait for the internet.
  final bool isStalled;

  /// Whether a surah or juz is playing or paused.
  bool get hasOpenPlayer =>
      currentJuzNumber != null || currentSurahNumber != null;

  bool isCurrentSurah(int surahNumber) => currentSurahNumber == surahNumber;

  bool isCurrentJuz(int juzNumber) => currentJuzNumber == juzNumber;

  /// Null keeps the old value. Use [withAudio] to change what is open.
  AudioState copyWith({
    PlaybackOwner? playbackOwner,
    AudioPlayerUiState? uiState,
    String? currentSurahName,
    JuzPosition? juzPosition,
    bool? isPlaying,
    bool? isLoading,
    bool? isStalled,
  }) {
    return AudioState(
      playbackOwner: playbackOwner ?? this.playbackOwner,
      uiState: uiState ?? this.uiState,
      currentSurahNumber: currentSurahNumber,
      currentSurahName: currentSurahName ?? this.currentSurahName,
      currentJuzNumber: currentJuzNumber,
      juzPosition: juzPosition ?? this.juzPosition,
      repeatRange: repeatRange,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isStalled: isStalled ?? this.isStalled,
    );
  }

  /// Opens other audio, or none. Whatever isn't given is cleared.
  AudioState withAudio({
    int? surahNumber,
    String? surahName,
    int? juzNumber,
    VerseRange? repeatRange,
  }) {
    return AudioState(
      playbackOwner: playbackOwner,
      uiState: uiState,
      currentSurahNumber: surahNumber,
      currentSurahName: surahName,
      currentJuzNumber: juzNumber,
      repeatRange: repeatRange,
      isPlaying: isPlaying,
      isLoading: isLoading,
      isStalled: isStalled,
    );
  }

  /// The player bar, opened if it was hidden.
  AudioState withPlayerShown() => uiState == AudioPlayerUiState.hidden
      ? copyWith(uiState: AudioPlayerUiState.expanded)
      : this;
}
