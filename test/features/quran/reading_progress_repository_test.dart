import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../test_helper.dart';

/// Runs on the app's real storage, so it also covers the saved data format.
void main() {
  setUp(setupTestStorage);

  Future<ReadingProgressRepository> openRepository() async =>
      ReadingProgressRepository(await openTestStorage());

  test('starts empty, with smart tracking on', () async {
    final progress = await openRepository();

    expect(progress.trackingMode, 'smart');
    expect(progress.isTracking, isTrue);
    expect(progress.totalRead, 0);
    expect(progress.remaining, 6236);
    expect(progress.completion, 0);
    expect(progress.lastUpdated(1), isNull);
  });

  test('tracking can be turned off', () async {
    final storage = await openTestStorage();
    await storage.setProgressTrackingMode('off');

    expect(ReadingProgressRepository(storage).isTracking, isFalse);
  });

  test('counts read verses per surah and overall', () async {
    final progress = await openRepository();

    await progress.markRead(2, {1, 5});
    await progress.markRead(1, {1, 2, 3, 4, 5, 6, 7});

    expect(progress.isRead(2, 5), isTrue);
    expect(progress.isRead(2, 4), isFalse);
    expect(progress.readCount(1), 7);
    expect(progress.readCount(2), 2);
    expect(progress.totalRead, 9);
    expect(progress.remaining, 6227);
    expect(progress.completion, closeTo(9 / 6236, 1e-9));
    expect(progress.completedSurahs, 1);
    expect(progress.lastUpdated(2), isNotNull);
  });

  test('undo only unmarks the given verses', () async {
    final progress = await openRepository();
    await progress.markRead(2, {1, 2, 3});

    await progress.markUnread(2, {2, 3});

    expect(progress.isRead(2, 1), isTrue);
    expect(progress.readCount(2), 1);
  });

  test('progress and the resume verse survive a restart', () async {
    final before = await openRepository();
    await before.markRead(114, {6});
    await before.setResumeAyah(2, 12);
    await Hive.close();

    final progress = await openRepository();
    expect(progress.isRead(114, 6), isTrue);
    expect(progress.resumeAyah(2), 12);

    await progress.clearResumeAyah(2);
    expect(progress.resumeAyah(2), isNull);
  });

  test('resetting a surah keeps the others, resetting all clears them',
      () async {
    final progress = await openRepository();
    await progress.markRead(1, {1, 2, 3, 4, 5, 6, 7});
    await progress.markRead(2, {1});
    await progress.setResumeAyah(1, 3);
    await progress.setResumeAyah(2, 12);

    await progress.resetSurah(1);
    expect(progress.readCount(1), 0);
    expect(progress.lastUpdated(1), isNull);
    expect(progress.resumeAyah(1), isNull);
    expect(progress.readCount(2), 1);
    expect(progress.resumeAyah(2), 12);

    await progress.resetAll();
    expect(progress.totalRead, 0);
    expect(progress.lastUpdated(2), isNull);
    expect(progress.resumeAyah(2), isNull);
  });
}
