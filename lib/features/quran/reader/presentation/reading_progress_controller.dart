import 'dart:math';

import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';

typedef VerseRef = ({int surah, int ayah});

/// Works out which verses were read in a reader, and saves them.
///
/// In `smart` mode verses count once they've been on screen long enough, and
/// are saved when the reader closes. The "mark as read" button saves right away.
class ReadingProgressController {
  ReadingProgressController({
    required this.verses,
    required this.repository,
    required this.onProgressSaved,
    required this.trackingMode,
  });

  /// The verses in the reader, in order. A verse is given below by its index
  /// in this list.
  final List<VerseRef> verses;
  final ReadingProgressRepository repository;
  final String trackingMode;

  /// Called with the furthest verse read.
  final void Function(int index) onProgressSaved;

  static const _visibilityThreshold = 0.6;
  static const _minTimeOnScreen = Duration(milliseconds: 1500);
  static const _minSessionTime = Duration(seconds: 5);
  static const _minSessionVerses = 2;
  static const _minSkippedVerses = 3;

  final _sessionStart = DateTime.now();
  final _timeOnScreen = <int, Duration>{};
  final _onScreenSince = <int, DateTime>{};
  bool _isFinished = false;

  Set<int> _lastSaved = {};

  /// Of the surahs in [_lastSaved].
  Map<int, int?> _resumeAyahsBeforeSave = {};

  /// [visibleFraction] is how much of the verse shows, or how much of the page
  /// it fills when it is taller than the page.
  void onVerseVisibilityChanged(int index, double visibleFraction) {
    if (trackingMode != 'smart' || _isFinished) return;

    final now = DateTime.now();
    _addTimeOnScreen(index, now);
    if (visibleFraction >= _visibilityThreshold) {
      _onScreenSince[index] = now;
    } else {
      _onScreenSince.remove(index);
    }
  }

  void _addTimeOnScreen(int index, DateTime now) {
    final since = _onScreenSince[index];
    if (since == null) return;
    _timeOnScreen[index] =
        (_timeOnScreen[index] ?? Duration.zero) + now.difference(since);
  }

  /// Saves the verses read in `smart` mode. Call when leaving the reader; only
  /// the first call counts.
  void saveProgress() {
    if (_isFinished) return;
    final newlyRead = _saveVersesRead();
    _isFinished = true;
    if (newlyRead.isNotEmpty) onProgressSaved(newlyRead.reduce(max));
  }

  /// Saves the verses read so far, without a message. Call when leaving the
  /// app, which may be closed from there.
  void saveInBackground() {
    if (!_isFinished) _saveVersesRead();
  }

  Set<int> _saveVersesRead() {
    if (trackingMode != 'smart') return const {};

    final now = DateTime.now();
    _onScreenSince.updateAll((index, _) {
      _addTimeOnScreen(index, now);
      return now;
    });

    final newlyRead = _unread([
      for (final MapEntry(key: index, value: time) in _timeOnScreen.entries)
        if (time >= _minTimeOnScreen) index,
    ]);
    final isTooShort = newlyRead.length < _minSessionVerses &&
        now.difference(_sessionStart) < _minSessionTime;
    if (newlyRead.isEmpty || isTooShort) return const {};

    _save(newlyRead);
    return newlyRead;
  }

  /// Marks the verse at [index] and everything before it in the reader.
  void markAsReadUpTo(int index) {
    if (trackingMode == 'off') return;

    final newlyRead = _unread([for (var i = 0; i <= index; i++) i]);
    if (newlyRead.isEmpty) return;

    _save(newlyRead);
    onProgressSaved(index);
  }

  Set<int> _unread(List<int> indexes) {
    final read = {
      for (final surah in {for (final i in indexes) verses[i].surah})
        surah: repository.readAyahs(surah),
    };
    return {
      for (final i in indexes)
        if (!read[verses[i].surah]!.contains(verses[i].ayah)) i,
    };
  }

  /// The verse numbers at [indexes], for each surah.
  Map<int, Set<int>> _bySurah(Set<int> indexes) {
    final ayahs = <int, Set<int>>{};
    for (final i in indexes) {
      ayahs.putIfAbsent(verses[i].surah, () => {}).add(verses[i].ayah);
    }
    return ayahs;
  }

  void _save(Set<int> newlyRead) {
    final bySurah = _bySurah(newlyRead);
    _lastSaved = newlyRead;
    _resumeAyahsBeforeSave = {
      for (final surah in bySurah.keys) surah: repository.resumeAyah(surah),
    };

    for (final MapEntry(key: surah, value: ayahs) in bySurah.entries) {
      repository.markRead(surah, ayahs);
      _updateResumeAyah(surah, ayahs);
    }
  }

  void _updateResumeAyah(int surah, Set<int> newlyRead) {
    final read = repository.readAyahs(surah);

    // A juz can start partway through a surah. The verses before that weren't
    // skipped.
    final firstUnread = verses
        .where((verse) => verse.surah == surah && !read.contains(verse.ayah))
        .firstOrNull
        ?.ayah;

    if (trackingMode == 'smart' &&
        firstUnread != null &&
        newlyRead.reduce(max) - firstUnread >= _minSkippedVerses) {
      repository.setResumeAyah(surah, firstUnread);
    } else if (trackingMode == 'manual' ||
        read.contains(_resumeAyahsBeforeSave[surah])) {
      repository.clearResumeAyah(surah);
    }
  }

  /// Takes back the last save, whether automatic or from the button.
  void undoLastSave() {
    if (_lastSaved.isEmpty) return;

    for (final MapEntry(key: surah, value: ayahs)
        in _bySurah(_lastSaved).entries) {
      repository.markUnread(surah, ayahs);
      if (_resumeAyahsBeforeSave[surah] case final ayah?) {
        repository.setResumeAyah(surah, ayah);
      } else {
        repository.clearResumeAyah(surah);
      }
    }

    // Verses still on screen start counting again from here.
    final now = DateTime.now();
    for (final index in _lastSaved) {
      _timeOnScreen.remove(index);
      if (_onScreenSince.containsKey(index)) _onScreenSince[index] = now;
    }
    _lastSaved = {};
  }

  void dispose() => saveProgress();
}
