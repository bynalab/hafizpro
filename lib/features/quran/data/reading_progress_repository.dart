import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

final readingProgressRepositoryProvider = Provider<ReadingProgressRepository>(
  (ref) => ReadingProgressRepository(getIt<IStorageService>()),
);

/// Which verses have been read, and where to resume a surah.
class ReadingProgressRepository {
  const ReadingProgressRepository(this._storage);

  final IStorageService _storage;

  static const int totalVerses = 6236;

  /// `smart`, `manual` or `off`.
  String get trackingMode => _storage.getProgressTrackingMode();

  bool get isTracking => trackingMode != 'off';

  int get totalRead => _storage.getTotalReadCount();

  int get remaining => totalVerses - totalRead;

  /// From 0 to 1.
  double get completion => _storage.getCompletionPercentage();

  int get completedSurahs => _storage.getCompletedSurahsCount();

  int readCount(int surahNumber) => _storage.getSurahReadCount(surahNumber);

  DateTime? lastUpdated(int surahNumber) =>
      _storage.getSurahLastUpdated(surahNumber);

  bool isRead(int surahNumber, int ayahNumber) =>
      _storage.isAyahCompleted(surahNumber, ayahNumber);

  Future<void> markRead(int surahNumber, Set<int> ayahNumbers) =>
      _storage.markSpecificAyahsAsRead(surahNumber, ayahNumbers);

  /// Marks every verse from the first one to [ayahNumber].
  Future<void> markReadUpTo(int surahNumber, int ayahNumber) =>
      _storage.markAyahsAsRead(surahNumber, ayahNumber);

  Future<void> markUnread(int surahNumber, Set<int> ayahNumbers) =>
      _storage.unmarkSpecificAyahsAsRead(surahNumber, ayahNumbers);

  /// First verse skipped in the last session, shown in the resume banner.
  int? resumeAyah(int surahNumber) => _storage.getSurahGap(surahNumber);

  Future<void> setResumeAyah(int surahNumber, int ayahNumber) =>
      _storage.setSurahGap(surahNumber, ayahNumber);

  Future<void> clearResumeAyah(int surahNumber) =>
      _storage.setSurahGap(surahNumber, null);

  Future<void> resetSurah(int surahNumber) =>
      _storage.clearSurahProgress(surahNumber);

  Future<void> resetAll() => _storage.clearAllProgress();
}
