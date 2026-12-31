import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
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
import 'package:hafiz_test/services/audio_state.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/internet_checker.dart';
import 'package:just_audio/just_audio.dart';

final audioCenterProvider =
    NotifierProvider<AudioCenter, AudioState>(AudioCenter.new);

/// Plays surahs, juzs and verses for the whole app.
class AudioCenter extends Notifier<AudioState> {
  late final _audioServices = getIt<AudioServices>();
  late final _quran = ref.read(quranRepositoryProvider);
  StreamSubscription<int?>? _indexSub;
  bool _isAutoAdvancing = false;
  bool _readingWasPlaylist = false;
  int _readingPlaylistIndexOffset = 0;
  PlaybackSnapshot? _readingSnapshot;
  PlaybackSnapshot? _takbeerResumeSnapshot;

  /// What each track of the loaded juz is.
  List<JuzPosition> _juzTracks = const [];

  @override
  AudioState build() {
    final playerStateSub =
        audioPlayer.playerStateStream.listen(_onPlayerStateChanged);
    final errorSub =
        audioPlayer.errorStream.listen((_) => _handlePlaybackFailed());
    ref.onDispose(() {
      playerStateSub.cancel();
      errorSub.cancel();
      _indexSub?.cancel();
      _stallTimer?.cancel();
    });

    return const AudioState();
  }

  /// For classes that are given this controller instead of a `ref`.
  AudioState get current => state;

  AudioPlayer get audioPlayer => _audioServices.audioPlayer;

  void setUiState(AudioPlayerUiState next) {
    if (state.uiState == next) return;
    state = state.copyWith(uiState: next);
  }

  bool _tryAutoAdvanceToNextSurah() {
    if (state.playbackOwner != PlaybackOwner.reading) return false;
    if (!_readingWasPlaylist) return false;

    final current = state.currentSurahNumber;
    if (_isAutoAdvancing || current == null || current >= surahList.length) {
      return false;
    }

    _isAutoAdvancing = true;

    unawaited(
      toggleSurah(findSurahByNumber(current + 1)).whenComplete(() {
        _isAutoAdvancing = false;
      }),
    );

    return true;
  }

  void _resetPlaybackSession() {
    _isAutoAdvancing = false;
    _readingWasPlaylist = false;
    _readingPlaylistIndexOffset = 0;
    state = AudioState(
      playbackOwner: state.playbackOwner,
      uiState: state.uiState,
    );
  }

  void _handlePlaybackCompleted() {
    final range = state.repeatRange;
    if (range == null) {
      _trackFinishedSurah();
    } else if (_continueSurahAfter(range)) {
      return;
    }
    if (_tryAutoAdvanceToNextSurah()) return;
    _resetPlaybackSession();
  }

  void _trackFinishedSurah() {
    final name = state.currentSurahName;
    if (state.playbackOwner != PlaybackOwner.reading) return;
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
  bool _continueSurahAfter(VerseRange range) {
    final number = state.currentSurahNumber;
    if (number == null || state.playbackOwner != PlaybackOwner.reading) {
      return false;
    }

    final surah = findSurahByNumber(number);
    if (range.end >= surah.numberOfAyahs) return false;

    unawaited(toggleSurah(surah, startIndex: range.end, forceReload: true));
    return true;
  }

  /// Where the open surah is, to come back to it later.
  PlaybackSnapshot? _takeSnapshot() {
    final number = state.currentSurahNumber;
    final name = state.currentSurahName;
    final index = audioPlayer.currentIndex;
    if (number == null || name == null || index == null) return null;

    return PlaybackSnapshot(
      surahNumber: number,
      surahName: name,
      index: index,
      position: audioPlayer.position,
    );
  }

  void saveStateForTakbeer() {
    _takbeerResumeSnapshot = _takeSnapshot();
    _resetPlaybackSession();
    setUiState(AudioPlayerUiState.hidden);
  }

  void _stopFollowingJuz() {
    _indexSub?.cancel();
    _indexSub = null;
  }

  void beginTestSession() {
    if (state.playbackOwner == PlaybackOwner.test) return;

    _readingSnapshot = _takeSnapshot();
    _stopFollowingJuz();
    if (audioPlayer.playing) {
      unawaited(_audioServices.pause(audioName: state.currentSurahName));
    }

    state = state.copyWith(playbackOwner: PlaybackOwner.test);
    _resetPlaybackSession();
  }

  Future<void> endTestSession() async {
    // Screens call this while they close, when providers can't change yet.
    await Future<void>.value();
    if (state.playbackOwner != PlaybackOwner.test) return;

    state = state.copyWith(playbackOwner: PlaybackOwner.reading);
    _stopFollowingJuz();

    await _audioServices.stop(trackEvent: false);
    _resetPlaybackSession();

    final snapshot = _readingSnapshot;
    _readingSnapshot = null;
    if (snapshot != null) {
      await _restoreReadingSession(snapshot);
    }
  }

  Future<void> _restoreReadingSession(PlaybackSnapshot snapshot) async {
    if (state.isLoading) return;
    if (state.playbackOwner != PlaybackOwner.reading) return;

    state = state
        .withAudio(
          surahNumber: snapshot.surahNumber,
          surahName: snapshot.surahName,
        )
        .copyWith(isLoading: true, isPlaying: false);

    try {
      final fullSurah = await _quran.getSurah(snapshot.surahNumber);
      if (fullSurah.ayahs.isEmpty) return;

      state = state.copyWith(currentSurahName: fullSurah.englishName);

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
      await _audioServices.pause(audioName: state.currentSurahName);
    } catch (_) {
      // Keep UI state cleared if restore fails.
      state = state.withAudio();
    } finally {
      state = state.copyWith(isLoading: false, isPlaying: false);
    }
  }

  void _onPlayerStateChanged(PlayerState playerState) {
    // Takbeer uses the same player.
    if (_audioServices.isTakbeerActive) return;

    _watchForStall(playerState);
    if (state.playbackOwner == PlaybackOwner.test) return;

    // When playback finishes, just_audio reports `processingState == completed`
    // (and playing is typically false). We need to reset our shared UI state
    // so dashboard/QuranView stop showing an active "Now Playing" session.
    if (playerState.processingState == ProcessingState.completed) {
      if (_isAutoAdvancing) return;
      _handlePlaybackCompleted();
      return;
    }

    if (playerState.playing != state.isPlaying) {
      state = state.copyWith(isPlaying: playerState.playing);
    }
  }

  /// The player gives up after a while without internet, but still says it is
  /// playing. Pausing lets people start it again.
  Future<void> _handlePlaybackFailed() async {
    if (_audioServices.isTakbeerActive) return;
    if (state.playbackOwner == PlaybackOwner.test || !audioPlayer.playing) {
      return;
    }
    await _audioServices.pause(audioName: state.currentSurahName);
    await _explainIfOffline();
  }

  Future<void> _explainIfOffline([Object? error]) async {
    if (error is! NoInternetException && await hasInternetConnection()) return;
    AppMessenger.showOfflineAudioDialog();
  }

  Timer? _stallTimer;

  /// The short wait between two verses doesn't count, or the loader would
  /// flash at each verse.
  void _watchForStall(PlayerState playerState) {
    final isWaiting = playerState.playing &&
        (playerState.processingState == ProcessingState.loading ||
            playerState.processingState == ProcessingState.buffering);
    if (isWaiting) {
      _stallTimer ??= Timer(
        const Duration(milliseconds: 500),
        () => state = state.copyWith(isStalled: true),
      );
      return;
    }

    _stallTimer?.cancel();
    _stallTimer = null;
    if (state.isStalled) state = state.copyWith(isStalled: false);
  }

  int get readingPlaylistIndexOffset => _readingPlaylistIndexOffset;

  /// Plays [start] through [end] (inclusive ayah indexes) on loop.
  ///
  /// `LoopMode.all` repeats whatever playlist is loaded, so this is the same
  /// mechanism as repeating a whole surah.
  Future<void> playRepeatingAyahs(Surah surah, int start, int end) async {
    if (state.isLoading) return;

    final full = await _quran.getSurah(surah.number, forPlayback: true);
    if (full.ayahs.isEmpty || full.isSurahLevelAudio) return;

    final from = start.clamp(0, full.ayahs.length - 1);
    final to = end.clamp(from, full.ayahs.length - 1);
    final sources = full.ayahs
        .sublist(from, to + 1)
        .map((ayah) => ayah.audioSource)
        .toList();

    _readingWasPlaylist = true;
    _readingPlaylistIndexOffset = -from;
    state = state
        .withAudio(
          surahNumber: full.number,
          surahName: full.englishName,
          repeatRange: (start: from + 1, end: to + 1),
        )
        .withPlayerShown()
        .copyWith(playbackOwner: PlaybackOwner.reading, isLoading: true);

    try {
      await _audioServices.setPlaylistAudio(sources);
      await audioPlayer.setLoopMode(LoopMode.all);
      await audioPlayer.seek(Duration.zero, index: 0);
      _play();
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Reloads what is open with the new reciter, at the same verse.
  Future<void> onReciterChanged() async {
    if (state.isLoading) return;
    final wasPlaying = audioPlayer.playing;

    if (state.currentSurahNumber case final number?
        when state.playbackOwner == PlaybackOwner.reading) {
      final track = audioPlayer.currentIndex ?? 0;
      await toggleSurah(
        findSurahByNumber(number),
        startIndex: max(0, track - _readingPlaylistIndexOffset),
        forceReload: true,
        startPlaying: wasPlaying,
      );
    } else if (state.currentJuzNumber case final number?
        when state.playbackOwner == PlaybackOwner.juz) {
      await toggleJuz(
        findJuzByNumber(number),
        startIndex: state.juzPosition?.verseIndex ?? 0,
        forceReload: true,
        startPlaying: wasPlaying,
      );
    }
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

  Future<void> toggleSurah(
    Surah surah, {
    int startIndex = 0,
    bool forceReload = false,
    bool startPlaying = true,
  }) async {
    if (state.isLoading) return;

    // Dismiss loop/Takbeer snapshot state and handle resume if matching
    final snapshot = _takbeerResumeSnapshot;
    _takbeerResumeSnapshot = null;

    if (snapshot != null && snapshot.surahNumber == surah.number) {
      _switchToReading();
      await _restoreReadingSession(snapshot);
      _play();
      return;
    }

    _switchToReading();

    if (!forceReload && state.isCurrentSurah(surah.number)) {
      return audioPlayer.playing ? _pause() : _play();
    }

    _readingWasPlaylist = true;
    _readingPlaylistIndexOffset = 0;
    state = state
        .withAudio(surahNumber: surah.number, surahName: surah.englishName)
        .copyWith(isLoading: true);

    try {
      final fullSurah = await _quran.getSurah(surah.number, forPlayback: true);
      if (fullSurah.ayahs.isEmpty) return;

      state = state.copyWith(currentSurahName: fullSurah.englishName);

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

        state = state.withPlayerShown();
        await _audioServices.setPlaylistAudio(playlist);
        // If we prepended a Bismillah track, it must play first.
        // Since we only prepend when startIndex == 0, we always seek to 0.
        final initialIndex =
            (_readingPlaylistIndexOffset == 1) ? 0 : startIndex;
        await audioPlayer.seek(Duration.zero, index: initialIndex);
      }
      state = state.copyWith(isPlaying: startPlaying);
      if (startPlaying) _play();
    } catch (e) {
      await _explainIfOffline(e);
      state = state.withAudio().copyWith(isPlaying: audioPlayer.playing);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  void _play() {
    state = state.withPlayerShown().copyWith(isPlaying: true);
    unawaited(_audioServices.play(audioName: state.currentSurahName));
  }

  Future<void> _pause() async {
    state = state.copyWith(isPlaying: false);
    await _audioServices.pause(audioName: state.currentSurahName);
  }

  /// Leaves a juz or a test.
  void _switchToReading() {
    if (state.playbackOwner == PlaybackOwner.reading) return;
    _stopFollowingJuz();
    state = state
        .withAudio(surahNumber: state.currentSurahNumber)
        .copyWith(playbackOwner: PlaybackOwner.reading);
  }

  Future<void> playFromAyahIndex(Surah surah, int index) async {
    if (state.isLoading) return;

    _takbeerResumeSnapshot = null; // Dismiss saved Takbeer state

    _switchToReading();

    // A repeat only has its own verses loaded. Any other verse ends it.
    final range = state.repeatRange;
    if (range != null && (index + 1 < range.start || index + 1 > range.end)) {
      return toggleSurah(surah, startIndex: index, forceReload: true);
    }

    // If the surah is already loaded, just seek to the requested ayah index and
    // continue the playlist instead of re-toggling (which would pause/resume).
    if (state.isCurrentSurah(surah.number) && audioPlayer.sequence.isNotEmpty) {
      final target = index + _readingPlaylistIndexOffset;
      final clamped = target.clamp(0, audioPlayer.sequence.length - 1);
      await audioPlayer.seek(Duration.zero, index: clamped);
      _play();
      return;
    }

    await toggleSurah(surah, startIndex: index);
  }

  /// The track that contains a verse. With one file per surah, that is the
  /// surah's track.
  int _juzTrackOf(int verseIndex) => _juzTracks.lastIndexWhere(
        (track) => !track.isBismillah && track.verseIndex <= verseIndex,
      );

  /// Whether the loaded juz is at the track that contains a verse.
  bool isAtJuzVerse(int verseIndex) =>
      state.juzPosition ==
      _juzTracks.elementAtOrNull(max(0, _juzTrackOf(verseIndex)));

  /// Plays from a verse, counted from the start of the juz, and carries on.
  Future<void> playJuzFromVerse(JuzModel juz, int verseIndex) async {
    if (state.isLoading) return;

    final isLoaded = state.playbackOwner == PlaybackOwner.juz &&
        state.isCurrentJuz(juz.number) &&
        audioPlayer.sequence.isNotEmpty;
    if (!isLoaded) return toggleJuz(juz, startIndex: verseIndex);

    final track = _juzTrackOf(verseIndex);
    if (track < 0) return;

    await audioPlayer.seek(Duration.zero, index: track);
    state = state.copyWith(juzPosition: _juzTracks[track]);
    _play();
  }

  Future<void> toggleJuz(
    JuzModel juz, {
    int startIndex = 0,
    bool forceReload = false,
    bool startPlaying = true,
  }) async {
    if (state.isLoading) return;

    _takbeerResumeSnapshot = null; // Dismiss saved Takbeer state

    if (!forceReload &&
        state.playbackOwner == PlaybackOwner.juz &&
        state.isCurrentJuz(juz.number) &&
        audioPlayer.sequence.isNotEmpty) {
      return audioPlayer.playing ? _pause() : _play();
    }

    state = state
        .withAudio(juzNumber: juz.number, surahName: 'Juz ${juz.number}')
        .copyWith(playbackOwner: PlaybackOwner.juz, isLoading: true);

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

      state = state.withPlayerShown();
      await _audioServices.setPlaylistAudio(playlist);
      _juzTracks = tracks;
      var firstTrack = max(0, _juzTrackOf(startIndex));
      if (firstTrack > 0 &&
          tracks[firstTrack - 1] ==
              (verseIndex: startIndex, isBismillah: true)) {
        firstTrack--;
      }
      await audioPlayer.seek(Duration.zero, index: firstTrack);
      state = state.copyWith(juzPosition: tracks[firstTrack]);

      await _indexSub?.cancel();
      _indexSub = audioPlayer.currentIndexStream.listen((track) {
        if (track == null || !state.isCurrentJuz(juz.number)) return;
        state = state.copyWith(juzPosition: _juzTracks.elementAtOrNull(track));
      });

      state = state.copyWith(isPlaying: startPlaying);
      if (startPlaying) _play();
    } catch (e) {
      await _explainIfOffline(e);
      state = state.withAudio().copyWith(isPlaying: audioPlayer.playing);
    } finally {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> stop() async {
    if (state.isLoading) return;
    final name = state.currentSurahName;
    _stopFollowingJuz();
    _resetPlaybackSession();
    setUiState(AudioPlayerUiState.hidden);
    await _audioServices.stop(audioName: name);
  }
}
