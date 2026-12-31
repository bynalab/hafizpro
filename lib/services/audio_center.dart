import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/playback_snapshot.model.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/internet_checker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:hafiz_test/features/takbeer/data/takbeer_audio_service.dart';

enum PlaybackOwner { reading, test, juz }

enum AudioPlayerUiState { hidden, collapsed, expanded }

/// Where a juz is playing: a verse, counted from the start of the juz, or the
/// bismillah before it.
typedef JuzPosition = ({int verseIndex, bool isBismillah});

class AudioCenter extends ChangeNotifier {
  final AudioServices _audioServices;
  final QuranRepository _quran;
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<PlayerException>? _errorSub;
  StreamSubscription<int?>? _indexSub;
  bool _isAutoAdvancing = false;
  bool _readingWasPlaylist = false;
  int _readingPlaylistIndexOffset = 0;

  /// Last ayah index when the loaded playlist is only a repeat range.
  int? _repeatRangeLastAyah;
  PlaybackOwner _playbackOwner = PlaybackOwner.reading;
  AudioPlayerUiState _uiState = AudioPlayerUiState.hidden;
  PlaybackSnapshot? _readingSnapshot;
  PlaybackSnapshot? _takbeerResumeSnapshot;

  final juzPositionNotifier = ValueNotifier<JuzPosition?>(null);

  /// What each track of the loaded juz is.
  List<JuzPosition> _juzTracks = const [];

  PlaybackOwner get playbackOwner => _playbackOwner;
  AudioPlayerUiState get uiState => _uiState;

  void setUiState(AudioPlayerUiState next) {
    if (_uiState == next) return;
    _uiState = next;
    notifyListeners();
  }

  bool _tryAutoAdvanceToNextSurah() {
    if (_playbackOwner != PlaybackOwner.reading) return false;
    if (!_readingWasPlaylist) return false;

    final current = currentSurahNumber;
    if (_isAutoAdvancing || current == null || current >= surahList.length) {
      return false;
    }

    _isAutoAdvancing = true;

    final nextNumber = current + 1;
    final nextName = surahList
        .firstWhere(
          (s) => s.number == nextNumber,
          orElse: () => Surah(number: nextNumber, englishName: 'Surah'),
        )
        .englishName;

    unawaited(
      toggleSurah(
        Surah(number: nextNumber, englishName: nextName),
        startIndex: 0,
      ).whenComplete(() {
        _isAutoAdvancing = false;
      }),
    );

    return true;
  }

  void _resetPlaybackSession() {
    _isAutoAdvancing = false;
    _readingWasPlaylist = false;
    _readingPlaylistIndexOffset = 0;
    _repeatRangeLastAyah = null;
    isPlaying = false;
    isLoading = false;
    currentSurahNumber = null;
    currentSurahName = null;
    currentJuzNumber = null;
    juzPositionNotifier.value = null;
    notifyListeners();
  }

  void _handlePlaybackCompleted() {
    final rangeEnd = _repeatRangeLastAyah;
    _repeatRangeLastAyah = null;
    if (rangeEnd != null && _continueSurahAfterRepeatRange(rangeEnd)) return;
    if (rangeEnd == null) _trackFinishedSurah();
    if (_tryAutoAdvanceToNextSurah()) return;
    _resetPlaybackSession();
  }

  void _trackFinishedSurah() {
    final name = currentSurahName;
    if (_playbackOwner != PlaybackOwner.reading) return;
    if (!_readingWasPlaylist || name == null) return;

    AnalyticsService.trackAudioComplete(
      name,
      surahName: name,
      wasPlaylist: true,
    );
    unawaited(RatingService.trackSurahListened());
  }

  /// A repeat range is a short playlist. When it finishes with looping off,
  /// keep going in this surah instead of treating that as the surah's end.
  bool _continueSurahAfterRepeatRange(int lastAyah) {
    final number = currentSurahNumber;
    if (number == null || _playbackOwner != PlaybackOwner.reading) return false;

    Surah? surah;
    for (final item in surahList) {
      if (item.number == number) {
        surah = item;
        break;
      }
    }
    if (surah == null || lastAyah >= surah.numberOfAyahs - 1) return false;

    unawaited(
      toggleSurah(
        Surah(
          number: number,
          englishName: currentSurahName ?? surah.englishName,
          numberOfAyahs: surah.numberOfAyahs,
        ),
        startIndex: lastAyah + 1,
        forceReload: true,
      ),
    );
    return true;
  }

  void _snapshotReadingSession() {
    final audioPlayer = _audioServices.audioPlayer;
    final current = currentSurahNumber;
    final name = currentSurahName;
    final idx = audioPlayer.currentIndex;

    if (current != null && name != null && idx != null) {
      _readingSnapshot = PlaybackSnapshot(
        surahNumber: current,
        surahName: name,
        index: idx,
        position: audioPlayer.position,
      );
    } else {
      _readingSnapshot = null;
    }
  }

  void saveStateForTakbeer() {
    final audioPlayer = _audioServices.audioPlayer;
    final current = currentSurahNumber;
    final name = currentSurahName;
    final idx = audioPlayer.currentIndex;

    if (current != null && name != null && idx != null) {
      _takbeerResumeSnapshot = PlaybackSnapshot(
        surahNumber: current,
        surahName: name,
        index: idx,
        position: audioPlayer.position,
      );
    } else {
      _takbeerResumeSnapshot = null;
    }

    _resetPlaybackSession();
    _uiState = AudioPlayerUiState.hidden;
    notifyListeners();
  }

  void beginTestSession() {
    if (_playbackOwner == PlaybackOwner.test) return;

    _snapshotReadingSession();

    _playbackOwner = PlaybackOwner.test;
    _indexSub?.cancel();
    _indexSub = null;
    juzPositionNotifier.value = null;

    if (_audioServices.audioPlayer.playing) {
      unawaited(_audioServices.pause(audioName: currentSurahName));
    }

    _resetPlaybackSession();
  }

  void endTestSession() {
    if (_playbackOwner != PlaybackOwner.test) return;
    unawaited(_endTestSessionAsync());
  }

  Future<void> _endTestSessionAsync() async {
    if (_playbackOwner != PlaybackOwner.test) return;

    _playbackOwner = PlaybackOwner.reading;

    _indexSub?.cancel();
    _indexSub = null;
    juzPositionNotifier.value = null;

    await _audioServices.stop(trackEvent: false);
    _resetPlaybackSession();

    final snapshot = _readingSnapshot;
    _readingSnapshot = null;
    if (snapshot != null) {
      await _restoreReadingSession(snapshot);
    }
  }

  Future<void> _restoreReadingSession(PlaybackSnapshot snapshot) async {
    if (isLoading) return;
    if (_playbackOwner != PlaybackOwner.reading) return;

    isLoading = true;
    currentSurahNumber = snapshot.surahNumber;
    currentSurahName = snapshot.surahName;
    isPlaying = false;
    notifyListeners();

    try {
      final fullSurah = await _quran.getSurah(snapshot.surahNumber);
      if (fullSurah.ayahs.isEmpty) return;

      currentSurahName = fullSurah.englishName;

      if (fullSurah.isSurahLevelAudio) {
        _readingPlaylistIndexOffset = 0;
        await _audioServices
            .setPlaylistAudio([fullSurah.ayahs.first.audioSource]);
      } else {
        // Keep playlist shape consistent with normal surah playback: if this
        // surah would normally have a prepended Bismillah track (Surah 1:1),
        // include it here too so snapshot indices remain valid.
        _readingPlaylistIndexOffset = 0;
        final canPrepend = fullSurah.number != 1 && fullSurah.number != 9;

        final playlist = <AudioSource>[];
        if (canPrepend) {
          final bismillah = await _getBismillah();
          if (bismillah != null) {
            playlist.add(bismillah.audioSource);
            _readingPlaylistIndexOffset = 1;
          }
        }

        playlist.addAll(fullSurah.audioSources);
        await _audioServices.setPlaylistAudio(playlist);
      }

      await _audioServices.seek(snapshot.position, index: snapshot.index);
      await _audioServices.pause(audioName: currentSurahName);
      isPlaying = false;
    } catch (_) {
      // Keep UI state cleared if restore fails.
      currentSurahNumber = null;
      currentSurahName = null;
      isPlaying = false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  AudioCenter({
    required AudioServices audioServices,
    required QuranRepository quran,
  })  : _audioServices = audioServices,
        _quran = quran {
    _playerStateSub =
        _audioServices.audioPlayer.playerStateStream.listen((state) {
      _watchForStall(state);
      if (_playbackOwner == PlaybackOwner.test) return;

      // When playback finishes, just_audio reports `processingState == completed`
      // (and playing is typically false). We need to reset our shared UI state
      // so dashboard/QuranView stop showing an active "Now Playing" session.
      if (state.processingState == ProcessingState.completed) {
        if (_isAutoAdvancing) return;
        _handlePlaybackCompleted();
        return;
      }

      final newPlaying = state.playing;
      if (newPlaying == isPlaying) return;

      if (newPlaying) {
        final takbeerSvc = TakbeerAudioService.instance;
        if (takbeerSvc.isTakbeerActive) {
          takbeerSvc.pause();
        }
      }

      isPlaying = newPlaying;
      notifyListeners();
    });
    _errorSub = _audioServices.audioPlayer.errorStream
        .listen((_) => _handlePlaybackFailed());
  }

  /// The player gives up after a while without internet, but still says it is
  /// playing. Pausing lets people start it again.
  Future<void> _handlePlaybackFailed() async {
    if (_playbackOwner == PlaybackOwner.test || !audioPlayer.playing) return;
    await _audioServices.pause(audioName: currentSurahName);
    await _explainIfOffline();
  }

  Future<void> _explainIfOffline() async {
    if (await hasInternetConnection()) return;
    AppMessenger.showOfflineAudioDialog();
  }

  int? currentSurahNumber;
  String? currentSurahName;
  int? currentJuzNumber;
  bool isPlaying = false;
  bool isLoading = false;

  /// Whether playing audio has stopped to wait for the internet.
  bool isStalled = false;
  Timer? _stallTimer;

  /// The short wait between two verses doesn't count, or the loader would
  /// flash at each verse.
  void _watchForStall(PlayerState state) {
    final isWaiting = state.playing &&
        (state.processingState == ProcessingState.loading ||
            state.processingState == ProcessingState.buffering);
    if (isWaiting) {
      _stallTimer ??= Timer(const Duration(milliseconds: 500), () {
        isStalled = true;
        notifyListeners();
      });
      return;
    }

    _stallTimer?.cancel();
    _stallTimer = null;
    if (!isStalled) return;
    isStalled = false;
    notifyListeners();
  }

  AudioPlayer get audioPlayer => _audioServices.audioPlayer;

  /// Whether a surah or juz is playing or paused.
  bool get hasOpenPlayer =>
      currentJuzNumber != null || currentSurahNumber != null;

  int get readingPlaylistIndexOffset => _readingPlaylistIndexOffset;

  /// Whether the player is on the bismillah track added before verse 1.
  bool get isAtBismillah =>
      _playbackOwner == PlaybackOwner.reading &&
      _readingPlaylistIndexOffset == 1 &&
      audioPlayer.currentIndex == 0;

  /// 1-based verse numbers while a repeat range playlist is loaded.
  ({int start, int end})? get repeatingAyahRange {
    final end = _repeatRangeLastAyah;
    if (end == null || _readingPlaylistIndexOffset >= 0) return null;
    return (start: -_readingPlaylistIndexOffset + 1, end: end + 1);
  }

  /// Plays [start] through [end] (inclusive ayah indexes) on loop.
  ///
  /// `LoopMode.all` repeats whatever playlist is loaded, so this is the same
  /// mechanism as repeating a whole surah.
  Future<void> playRepeatingAyahs(Surah surah, int start, int end) async {
    if (isLoading) return;

    final full = await _quran.getSurah(surah.number, forPlayback: true);
    if (full.ayahs.isEmpty || full.isSurahLevelAudio) return;

    final from = start.clamp(0, full.ayahs.length - 1);
    final to = end.clamp(from, full.ayahs.length - 1);
    final sources = full.ayahs
        .sublist(from, to + 1)
        .map((ayah) => ayah.audioSource)
        .toList();

    _playbackOwner = PlaybackOwner.reading;
    _readingWasPlaylist = true;
    _readingPlaylistIndexOffset = -from;
    _repeatRangeLastAyah = to;
    currentSurahNumber = full.number;
    currentSurahName = full.englishName;
    currentJuzNumber = null;
    if (_uiState == AudioPlayerUiState.hidden) {
      _uiState = AudioPlayerUiState.expanded;
    }
    isLoading = true;
    notifyListeners();

    try {
      await _audioServices.setPlaylistAudio(sources);
      await audioPlayer.setLoopMode(LoopMode.all);
      await audioPlayer.seek(Duration.zero, index: 0);
      unawaited(_audioServices.play(audioName: full.englishName));
      isPlaying = true;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> onReciterChanged() async {
    final audioPlayer = _audioServices.audioPlayer;
    final wasPlaying = audioPlayer.playing;

    if (isLoading) return;

    if (_playbackOwner == PlaybackOwner.reading && currentSurahNumber != null) {
      final n = currentSurahNumber!;
      final idx = audioPlayer.currentIndex ?? 0;
      final mapped = (idx - _readingPlaylistIndexOffset);
      final startIndex = mapped < 0 ? 0 : mapped;

      final fallbackName = surahList
          .firstWhere(
            (s) => s.number == n,
            orElse: () => Surah(number: n, englishName: 'Surah'),
          )
          .englishName;

      await toggleSurah(
        Surah(number: n, englishName: currentSurahName ?? fallbackName),
        startIndex: startIndex,
        forceReload: true,
        startPlaying: wasPlaying,
      );

      return;
    }

    if (_playbackOwner == PlaybackOwner.juz && currentJuzNumber != null) {
      final j = currentJuzNumber!;
      final startIndex = juzPositionNotifier.value?.verseIndex ?? 0;
      await toggleJuz(
        findJuzByNumber(j),
        startIndex: startIndex,
        forceReload: true,
        startPlaying: wasPlaying,
      );
    }
  }

  bool isCurrentSurah(int surahNumber) => currentSurahNumber == surahNumber;

  bool isCurrentJuz(int juzNumber) => currentJuzNumber == juzNumber;

  void setCurrentSurah(Surah surah) {
    currentSurahNumber = surah.number;
    currentSurahName = surah.englishName;
    notifyListeners();
  }

  bool _shouldPrependBismillah({
    required int surahNumber,
    required int startIndex,
    required Surah fullSurah,
  }) {
    if (startIndex != 0) return false;
    if (surahNumber == 1 || surahNumber == 9) return false;
    if (fullSurah.ayahs.isEmpty) return false;
    if (fullSurah.isSurahLevelAudio) return false;

    return true;
  }

  /// Null when it can't be played, such as offline without Al-Fatihah
  /// downloaded. Verses should still play then.
  Future<Ayah?> _getBismillah() async {
    try {
      final surah1 = await _quran.getSurah(1, forPlayback: true);
      if (surah1.ayahs.isEmpty) return null;
      if (surah1.isSurahLevelAudio) return null;

      return surah1.ayahs.first;
    } catch (_) {
      return null;
    }
  }

  Future<void> playSingleAyah(Surah surah, AudioSource source) async {
    if (isLoading) return;

    _takbeerResumeSnapshot = null; // Dismiss saved Takbeer state

    isLoading = true;
    _readingWasPlaylist = false;
    setCurrentSurah(surah);

    try {
      if (_uiState == AudioPlayerUiState.hidden) {
        _uiState = AudioPlayerUiState.expanded;
      }

      await _audioServices.setAudioSource(source);
      isPlaying = true;
      unawaited(_audioServices.play(audioName: currentSurahName));
    } catch (e) {
      await _explainIfOffline();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleSurah(
    Surah surah, {
    int startIndex = 0,
    bool forceReload = false,
    bool startPlaying = true,
  }) async {
    if (isLoading) return;

    // Dismiss loop/Takbeer snapshot state and handle resume if matching
    final snapshot = _takbeerResumeSnapshot;
    _takbeerResumeSnapshot = null;

    if (snapshot != null && snapshot.surahNumber == surah.number) {
      if (_playbackOwner != PlaybackOwner.reading) {
        _playbackOwner = PlaybackOwner.reading;
        currentJuzNumber = null;
        _indexSub?.cancel();
        _indexSub = null;
        juzPositionNotifier.value = null;
      }

      await _restoreReadingSession(snapshot);
      unawaited(_audioServices.play(audioName: currentSurahName));
      isPlaying = true;
      notifyListeners();
      return;
    }

    if (_playbackOwner != PlaybackOwner.reading) {
      _playbackOwner = PlaybackOwner.reading;
      currentJuzNumber = null;
      _indexSub?.cancel();
      _indexSub = null;
      juzPositionNotifier.value = null;
    }

    final audioPlayer = _audioServices.audioPlayer;

    if (!forceReload && currentSurahNumber == surah.number) {
      if (audioPlayer.playing) {
        isPlaying = false;
        notifyListeners();
        await _audioServices.pause(audioName: currentSurahName);
      } else {
        isPlaying = true;
        notifyListeners();
        unawaited(_audioServices.play(audioName: currentSurahName));
      }
      return;
    }

    isLoading = true;
    _readingWasPlaylist = true;
    _readingPlaylistIndexOffset = 0;
    _repeatRangeLastAyah = null;
    currentSurahNumber = surah.number;
    currentSurahName = surah.englishName;
    currentJuzNumber = null;
    notifyListeners();

    try {
      final fullSurah = await _quran.getSurah(surah.number, forPlayback: true);
      if (fullSurah.ayahs.isEmpty) return;

      currentSurahName = fullSurah.englishName;

      if (fullSurah.isSurahLevelAudio) {
        _readingPlaylistIndexOffset = 0;
        await _audioServices
            .setPlaylistAudio([fullSurah.ayahs.first.audioSource]);
        await audioPlayer.seek(Duration.zero, index: 0);
      } else {
        final bismillah = _shouldPrependBismillah(
          surahNumber: fullSurah.number,
          startIndex: startIndex,
          fullSurah: fullSurah,
        )
            ? await _getBismillah()
            : null;

        _readingPlaylistIndexOffset = bismillah == null ? 0 : 1;

        final playlist =
            fullSurah.audioSources.prependBismillah(bismillah?.audioSource);

        if (_uiState == AudioPlayerUiState.hidden) {
          _uiState = AudioPlayerUiState.expanded;
        }

        await _audioServices.setPlaylistAudio(playlist);
        // If we prepended a Bismillah track, it must play first.
        // Since we only prepend when startIndex == 0, we always seek to 0.
        final initialIndex =
            (_readingPlaylistIndexOffset == 1) ? 0 : startIndex;
        await audioPlayer.seek(Duration.zero, index: initialIndex);
      }
      if (startPlaying) {
        unawaited(_audioServices.play(audioName: fullSurah.englishName));
      }

      isPlaying = startPlaying;
    } catch (e) {
      isPlaying = audioPlayer.playing;
      currentSurahNumber = null;
      currentSurahName = null;
      await _explainIfOffline();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> playFromAyahIndex(Surah surah, int index) async {
    if (isLoading) return;

    _takbeerResumeSnapshot = null; // Dismiss saved Takbeer state

    // Force reading mode for surah playback.
    if (_playbackOwner != PlaybackOwner.reading) {
      _playbackOwner = PlaybackOwner.reading;
      currentJuzNumber = null;
      _indexSub?.cancel();
      _indexSub = null;
      juzPositionNotifier.value = null;
    }

    final audioPlayer = _audioServices.audioPlayer;

    // If the surah is already loaded, just seek to the requested ayah index and
    // continue the playlist instead of re-toggling (which would pause/resume).
    if (currentSurahNumber == surah.number && audioPlayer.sequence.isNotEmpty) {
      final target = index + _readingPlaylistIndexOffset;
      final clamped = target.clamp(0, audioPlayer.sequence.length - 1);
      await audioPlayer.seek(Duration.zero, index: clamped);
      isPlaying = true;
      notifyListeners();
      unawaited(_audioServices.play(audioName: currentSurahName));
      return;
    }

    await toggleSurah(surah, startIndex: index);
  }

  /// The track that contains a verse. With one file per surah, that is the
  /// surah's track.
  int _juzTrackOf(int verseIndex) => _juzTracks.lastIndexWhere(
        (track) => !track.isBismillah && track.verseIndex <= verseIndex,
      );

  /// Plays from a verse, counted from the start of the juz, and carries on.
  Future<void> playJuzFromVerse(JuzModel juz, int verseIndex) async {
    if (isLoading) return;

    final isLoaded = _playbackOwner == PlaybackOwner.juz &&
        isCurrentJuz(juz.number) &&
        audioPlayer.sequence.isNotEmpty;
    if (!isLoaded) return toggleJuz(juz, startIndex: verseIndex);

    final track = _juzTrackOf(verseIndex);
    if (track < 0) return;

    if (_uiState == AudioPlayerUiState.hidden) {
      _uiState = AudioPlayerUiState.expanded;
    }
    await audioPlayer.seek(Duration.zero, index: track);
    juzPositionNotifier.value = _juzTracks[track];
    isPlaying = true;
    notifyListeners();
    unawaited(_audioServices.play(audioName: currentSurahName));
  }

  Future<void> toggleJuz(
    JuzModel juz, {
    int startIndex = 0,
    bool forceReload = false,
    bool startPlaying = true,
  }) async {
    if (isLoading) return;

    _takbeerResumeSnapshot = null; // Dismiss saved Takbeer state

    final audioPlayer = _audioServices.audioPlayer;

    if (!forceReload &&
        _playbackOwner == PlaybackOwner.juz &&
        currentJuzNumber == juz.number) {
      if (audioPlayer.sequence.isEmpty) {
        // Fall through to rebuild playlist.
      } else {
        if (audioPlayer.playing) {
          isPlaying = false;
          notifyListeners();
          await _audioServices.pause(audioName: currentSurahName);
          return;
        }

        if (_uiState == AudioPlayerUiState.hidden) {
          _uiState = AudioPlayerUiState.expanded;
        }

        isPlaying = true;
        notifyListeners();
        unawaited(_audioServices.play(audioName: currentSurahName));
        return;
      }
    }

    isLoading = true;
    _playbackOwner = PlaybackOwner.juz;
    currentJuzNumber = juz.number;
    currentSurahNumber = null;
    currentSurahName = 'Juz ${juz.number}';
    juzPositionNotifier.value = null;
    notifyListeners();

    try {
      final playlist = <AudioSource>[];
      final tracks = <JuzPosition>[];
      var verseIndex = 0;

      final hasBismillah = juz
          .surahRanges()
          .any((r) => r.startAyah == 1 && Bismillah.shouldShow(r.surahNumber));
      final bismillah = hasBismillah ? await _getBismillah() : null;

      for (final range in juz.surahRanges()) {
        final full =
            await _quran.getSurah(range.surahNumber, forPlayback: true);
        if (full.ayahs.isEmpty) continue;

        final endAyah = range.endAyah ?? full.numberOfAyahs;
        final startIndex = range.startAyah - 1;
        final endIndexInclusive = endAyah - 1;

        if (startIndex < 0 || endIndexInclusive < 0) continue;
        final clampedStart = startIndex.clamp(0, full.ayahs.length - 1);
        final clampedEnd = endIndexInclusive.clamp(0, full.ayahs.length - 1);
        if (clampedEnd < clampedStart) continue;

        final slice = full.ayahs.sublist(clampedStart, clampedEnd + 1);
        if (bismillah != null &&
            clampedStart == 0 &&
            Bismillah.shouldShow(range.surahNumber) &&
            !full.isSurahLevelAudio) {
          // The player needs a separate source for each track.
          playlist.add(bismillah.audioSource);
          tracks.add((verseIndex: verseIndex, isBismillah: true));
        }
        // One file for the whole surah is one track, not one per verse.
        final trackCount = full.isSurahLevelAudio ? 1 : slice.length;
        for (var i = 0; i < trackCount; i++) {
          playlist.add(slice[i].audioSource);
          tracks.add((verseIndex: verseIndex + i, isBismillah: false));
        }
        verseIndex += slice.length;
      }

      if (playlist.isEmpty) {
        throw Exception('No verses available for Juz ${juz.number}');
      }

      if (_uiState == AudioPlayerUiState.hidden) {
        _uiState = AudioPlayerUiState.expanded;
      }

      await _audioServices.setPlaylistAudio(playlist);
      _juzTracks = tracks;
      var firstTrack = max(0, _juzTrackOf(startIndex));
      if (firstTrack > 0 &&
          tracks[firstTrack - 1] ==
              (verseIndex: startIndex, isBismillah: true)) {
        firstTrack--;
      }
      await audioPlayer.seek(Duration.zero, index: firstTrack);
      juzPositionNotifier.value = tracks[firstTrack];

      await _indexSub?.cancel();
      _indexSub = audioPlayer.currentIndexStream.listen((idx) {
        if (_playbackOwner != PlaybackOwner.juz) return;
        if (currentJuzNumber != juz.number) return;
        juzPositionNotifier.value =
            idx == null ? null : _juzTracks.elementAtOrNull(idx);
      });

      if (startPlaying) {
        unawaited(_audioServices.play(audioName: currentSurahName));
      }

      isPlaying = startPlaying;
    } catch (e) {
      isPlaying = audioPlayer.playing;
      currentJuzNumber = null;
      currentSurahName = null;
      await _explainIfOffline();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    if (isLoading) return;
    final name = currentSurahName;
    _indexSub?.cancel();
    _indexSub = null;
    _uiState = AudioPlayerUiState.hidden;
    _resetPlaybackSession();
    await _audioServices.stop(audioName: name);
  }

  @override
  void dispose() {
    _playerStateSub?.cancel();
    _errorSub?.cancel();
    _stallTimer?.cancel();
    _indexSub?.cancel();
    juzPositionNotifier.dispose();

    super.dispose();
  }
}
