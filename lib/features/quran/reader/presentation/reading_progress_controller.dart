import 'dart:math';

import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';

/// Works out which verses of a surah were read, and saves them.
///
/// In `smart` mode verses count once they've been on screen long enough, and
/// are saved when the reader closes. The "mark as read" button saves right away.
class ReadingProgressController {
  ReadingProgressController({
    required this.surahNumber,
    required this.repository,
    required this.onProgressSaved,
    required this.trackingMode,
  });

  final int surahNumber;
  final ReadingProgressRepository repository;
  final String trackingMode;

  /// Called with the furthest verse read.
  final void Function(int ayahNumber) onProgressSaved;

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
  int? _resumeAyahBeforeSave;

  void onVerseVisibilityChanged(int index, double visibleFraction) {
    if (trackingMode != 'smart' || _isFinished) return;

    final ayahNumber = index + 1;
    final now = DateTime.now();
    _addTimeOnScreen(ayahNumber, now);
    if (visibleFraction >= _visibilityThreshold) {
      _onScreenSince[ayahNumber] = now;
    } else {
      _onScreenSince.remove(ayahNumber);
    }
  }

  void _addTimeOnScreen(int ayahNumber, DateTime now) {
    final since = _onScreenSince[ayahNumber];
    if (since == null) return;
    _timeOnScreen[ayahNumber] =
        (_timeOnScreen[ayahNumber] ?? Duration.zero) + now.difference(since);
  }

  /// Saves the verses read in `smart` mode. Call when leaving the reader; only
  /// the first call counts.
  void saveProgress() {
    if (trackingMode != 'smart' || _isFinished) return;
    _isFinished = true;

    final now = DateTime.now();
    for (final ayahNumber in _onScreenSince.keys) {
      _addTimeOnScreen(ayahNumber, now);
    }

    final alreadyRead = repository.readAyahs(surahNumber);
    final newlyRead = {
      for (final MapEntry(key: ayahNumber, value: time)
          in _timeOnScreen.entries)
        if (time >= _minTimeOnScreen && !alreadyRead.contains(ayahNumber))
          ayahNumber,
    };
    if (newlyRead.isEmpty) return;

    final isTooShort = newlyRead.length < _minSessionVerses &&
        now.difference(_sessionStart) < _minSessionTime;
    if (isTooShort) return;

    _save(newlyRead, alreadyRead);
    onProgressSaved(newlyRead.reduce(max));
  }

  /// Marks the verse at [index] and everything before it.
  void markAsReadUpTo(int index) {
    if (trackingMode == 'off') return;

    final alreadyRead = repository.readAyahs(surahNumber);
    final newlyRead = {
      for (var n = 1; n <= index + 1; n++)
        if (!alreadyRead.contains(n)) n,
    };
    if (newlyRead.isEmpty) return;

    _save(newlyRead, alreadyRead);
    onProgressSaved(index + 1);
  }

  void _save(Set<int> newlyRead, Set<int> alreadyRead) {
    _lastSaved = newlyRead;
    _resumeAyahBeforeSave = repository.resumeAyah(surahNumber);
    repository.markRead(surahNumber, newlyRead);

    final read = alreadyRead.union(newlyRead);
    var firstUnread = 1;
    while (read.contains(firstUnread)) {
      firstUnread++;
    }

    if (trackingMode == 'smart' &&
        newlyRead.reduce(max) - firstUnread >= _minSkippedVerses) {
      repository.setResumeAyah(surahNumber, firstUnread);
    } else if (trackingMode == 'manual' ||
        read.contains(_resumeAyahBeforeSave)) {
      repository.clearResumeAyah(surahNumber);
    }
  }

  /// Takes back the last save, whether automatic or from the button.
  void undoLastSave() {
    if (_lastSaved.isEmpty) return;

    repository.markUnread(surahNumber, _lastSaved);
    if (_resumeAyahBeforeSave case final ayahNumber?) {
      repository.setResumeAyah(surahNumber, ayahNumber);
    } else {
      repository.clearResumeAyah(surahNumber);
    }

    // Verses still on screen start counting again from here.
    final now = DateTime.now();
    for (final ayahNumber in _lastSaved) {
      _timeOnScreen.remove(ayahNumber);
      if (_onScreenSince.containsKey(ayahNumber)) {
        _onScreenSince[ayahNumber] = now;
      }
    }
    _lastSaved = {};
  }

  void dispose() => saveProgress();
}
