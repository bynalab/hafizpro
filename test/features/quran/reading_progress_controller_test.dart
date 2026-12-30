import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';

import '../../test_helper.dart';

/// Verses are given by index, so `[0, 1]` is verses 1 and 2.
extension on ReadingProgressController {
  void show(Iterable<int> indexes) {
    for (final index in indexes) {
      onVerseVisibilityChanged(index, 1);
    }
  }

  void hide(Iterable<int> indexes) {
    for (final index in indexes) {
      onVerseVisibilityChanged(index, 0);
    }
  }
}

void main() {
  late ReadingProgressRepository progress;
  late List<int> reported;
  late List<VerseRef> verses;

  setUp(() async {
    verses = [for (var n = 1; n <= 286; n++) (surah: 2, ayah: n)];
    await setupTestStorage();
    // The controller doesn't wait for its saves, so let them finish first.
    addTearDown(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    progress = ReadingProgressRepository(await openTestStorage());
    reported = [];
  });

  ReadingProgressController controller([String mode = 'smart']) =>
      ReadingProgressController(
        verses: verses,
        repository: progress,
        // Reported by index, compared as verse numbers.
        onProgressSaved: (index) => reported.add(verses[index].ayah),
        trackingMode: mode,
      );

  // The controller reads the real clock, so these tests wait for real.
  Future<void> wait(int milliseconds) =>
      Future<void>.delayed(Duration(milliseconds: milliseconds));

  group('smart', () {
    test('saves a session of two verses in a long surah', () async {
      final reader = controller()..show([0, 1]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), {1, 2});
      expect(reported, [2]);
    });

    test('saves a single verse once the session lasts five seconds', () async {
      final reader = controller()..show([0]);
      await wait(5100);
      reader.saveProgress();

      expect(progress.readAyahs(2), {1});
    });

    test('ignores a single verse in a shorter session', () async {
      final reader = controller()..show([0]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), isEmpty);
    });

    test('ignores verses that were only skimmed past', () {
      controller()
        ..show([0, 1])
        ..saveProgress();

      expect(progress.readAyahs(2), isEmpty);
    });

    test('adds up the time a verse is on screen', () async {
      final reader = controller()..show([0, 1]);
      await wait(900);
      reader.hide([0, 1]);
      await wait(100);
      reader.show([0, 1]);
      await wait(900);
      reader.saveProgress();

      expect(progress.readAyahs(2), {1, 2});
    });

    test('reports the furthest verse when reading starts partway', () async {
      final reader = controller()..show([49, 50]);
      await wait(1600);
      reader.saveProgress();

      expect(reported, [51]);
      expect(progress.resumeAyah(2), 1);
    });

    test('saves verses before the ones read earlier', () async {
      await progress.markRead(2, {50, 51, 52, 53, 54, 55});
      await progress.setResumeAyah(2, 1);

      final reader = controller()..show([0, 1]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), {1, 2, 50, 51, 52, 53, 54, 55});
      expect(reported, [2]);
      expect(progress.resumeAyah(2), isNull);
    });

    test('keeps saving what is read after tapping the button', () async {
      final reader = controller()..markAsReadUpTo(4);
      reader.show([5, 6]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), {1, 2, 3, 4, 5, 6, 7});
      expect(reported, [5, 7]);
    });

    test('undo takes back an automatic save, and closing keeps it that way',
        () async {
      await progress.markRead(2, {1});
      await progress.setResumeAyah(2, 9);
      final reader = controller()..show([49, 50]);
      await wait(1600);
      reader.saveProgress();
      expect(progress.readAyahs(2), {1, 50, 51});

      reader.undoLastSave();
      reader.dispose();

      expect(progress.readAyahs(2), {1});
      expect(progress.resumeAyah(2), 9);
    });
  });

  group('juz', () {
    // Juz 3 starts at 2:253 and goes on into surah 3.
    setUp(() => verses = [
          for (var n = 253; n <= 286; n++) (surah: 2, ayah: n),
          for (var n = 1; n <= 92; n++) (surah: 3, ayah: n),
        ]);

    test('saves verses of two surahs, and undo takes back both', () async {
      final reader = controller()..show([32, 33, 34, 35]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), {285, 286});
      expect(progress.readAyahs(3), {1, 2});
      expect(reported, [2]);

      reader.undoLastSave();
      expect(progress.totalRead, 0);
    });

    test('verses before the juz are not skipped verses', () async {
      final reader = controller()..show([0, 1, 2, 3, 4]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), {253, 254, 255, 256, 257});
      expect(progress.resumeAyah(2), isNull);
    });

    test('the button marks everything before it in the juz', () {
      controller('manual').markAsReadUpTo(35);

      expect(progress.readAyahs(2), {for (var n = 253; n <= 286; n++) n});
      expect(progress.readAyahs(3), {1, 2});
    });
  });

  test('saving in the background is silent, and reading goes on', () async {
    final reader = controller()..show([0, 1]);
    await wait(1600);
    reader.saveInBackground();
    expect(progress.readAyahs(2), {1, 2});
    expect(reported, isEmpty);

    reader
      ..hide([0, 1])
      ..show([2, 3]);
    await wait(1600);
    reader.saveProgress();
    expect(progress.readAyahs(2), {1, 2, 3, 4});
    expect(reported, [4]);
  });

  group('manual', () {
    test('marks the tapped verse and everything before it', () async {
      await progress.markRead(2, {15, 20});
      controller('manual')
        ..markAsReadUpTo(9)
        ..markAsReadUpTo(19);

      expect(progress.readAyahs(2), {for (var n = 1; n <= 20; n++) n});
      expect(reported, [10, 20]);
    });

    test('undo only unmarks the last tap', () async {
      await progress.markRead(2, {15});
      controller('manual')
        ..markAsReadUpTo(9)
        ..markAsReadUpTo(19)
        ..undoLastSave();

      expect(progress.readAyahs(2), {for (var n = 1; n <= 10; n++) n, 15});
    });

    test('does not track what is on screen', () async {
      final reader = controller('manual')..show([0, 1]);
      await wait(1600);
      reader.saveProgress();

      expect(progress.readAyahs(2), isEmpty);
    });
  });

  test('off saves nothing', () {
    controller('off').markAsReadUpTo(9);

    expect(progress.readAyahs(2), isEmpty);
  });
}
