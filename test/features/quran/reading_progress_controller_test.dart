import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

void main() {
  late MockIStorageService storage;

  setUp(() {
    storage = MockIStorageService();
    when(() => storage.getSurahReadCount(any())).thenReturn(0);
    when(() => storage.isAyahCompleted(any(), any())).thenReturn(false);
    when(() => storage.markSpecificAyahsAsRead(any(), any()))
        .thenAnswer((_) async {});
  });

  ReadingProgressController smartController() => ReadingProgressController(
        surahNumber: 2,
        repository: ReadingProgressRepository(storage),
        onProgressSaved: (_) {},
        trackingMode: 'smart',
      );

  // The controller reads the real clock, so these tests wait for real.
  test('saves a session of two verses in a long surah', () async {
    final controller = smartController()
      ..onVerseVisibilityChanged(0, 1)
      ..onVerseVisibilityChanged(1, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1600));

    controller.saveProgress();

    verify(() => storage.markSpecificAyahsAsRead(2, {1, 2})).called(1);
  });

  test('saves a single verse once the session lasts five seconds', () async {
    final controller = smartController()..onVerseVisibilityChanged(0, 1);
    await Future<void>.delayed(const Duration(milliseconds: 5100));

    controller.saveProgress();

    verify(() => storage.markSpecificAyahsAsRead(2, {1})).called(1);
  });

  test('ignores a single verse in a shorter session', () async {
    final controller = smartController()..onVerseVisibilityChanged(0, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1600));

    controller.saveProgress();

    verifyNever(() => storage.markSpecificAyahsAsRead(any(), any()));
  });

  test('ignores verses that were only skimmed past', () {
    smartController()
      ..onVerseVisibilityChanged(0, 1)
      ..onVerseVisibilityChanged(1, 1)
      ..saveProgress();

    verifyNever(() => storage.markSpecificAyahsAsRead(any(), any()));
  });

  test('reports the furthest verse when reading starts partway', () async {
    when(() => storage.setSurahGap(any(), any())).thenAnswer((_) async {});
    int? reported;
    final controller = ReadingProgressController(
      surahNumber: 2,
      repository: ReadingProgressRepository(storage),
      onProgressSaved: (ayah) => reported = ayah,
      trackingMode: 'smart',
    )
      ..onVerseVisibilityChanged(49, 1)
      ..onVerseVisibilityChanged(50, 1);
    await Future<void>.delayed(const Duration(milliseconds: 1600));

    controller.saveProgress();

    expect(reported, 51);
  });

  test('reports the verse that was tapped in manual mode', () {
    when(() => storage.setSurahGap(any(), any())).thenAnswer((_) async {});
    final reported = <int>[];
    ReadingProgressController(
      surahNumber: 2,
      repository: ReadingProgressRepository(storage),
      onProgressSaved: reported.add,
      trackingMode: 'manual',
    )
      ..markAsReadUpTo(9)
      ..markAsReadUpTo(19);

    expect(reported, [10, 20]);
  });
}
