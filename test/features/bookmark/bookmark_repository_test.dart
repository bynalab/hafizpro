import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/bookmark/data/bookmark_repository.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/services/storage/hive_storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Runs on the app's real storage, so it also covers the saved data format.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final baqara = findSurahByNumber(2);
  final verse5 = Ayah(numberInSurah: 5);
  final verse6 = Ayah(numberInSurah: 6);

  late Directory directory;

  Future<BookmarkRepository> openRepository() async {
    final storage = HiveStorageService();
    await storage.init(await SharedPreferences.getInstance());
    return BookmarkRepository(storage);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('bookmarks');
    messenger.setMockMethodCallHandler(
      pathProvider,
      (_) async => directory.path,
    );
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    await Hive.close();
    messenger.setMockMethodCallHandler(pathProvider, null);
    await directory.delete(recursive: true);
  });

  test('toggle saves a verse, then removes it', () async {
    final repository = await openRepository();

    await repository.toggle(
      surah: baqara,
      ayah: verse5,
      viewContext: BookmarkViewContext.surah,
    );
    expect(repository.isBookmarked(baqara, verse5), isTrue);
    expect(repository.isBookmarked(baqara, verse6), isFalse);

    await repository.toggle(
      surah: baqara,
      ayah: verse5,
      viewContext: BookmarkViewContext.surah,
    );
    expect(repository.getAll(), isEmpty);
  });

  test('a verse saved in a juz can be removed from the surah reader', () async {
    final repository = await openRepository();

    await repository.toggle(
      surah: baqara,
      ayah: verse5,
      viewContext: BookmarkViewContext.juz,
      juzNumber: 1,
    );
    await repository.toggle(
      surah: baqara,
      ayah: verse5,
      viewContext: BookmarkViewContext.surah,
    );

    expect(repository.getAll(), isEmpty);
  });

  test('bookmarks survive a restart, newest first', () async {
    final repository = await openRepository();
    await repository.toggle(
      surah: baqara,
      ayah: verse5,
      viewContext: BookmarkViewContext.surah,
    );
    await Future<void>.delayed(const Duration(milliseconds: 2));
    await repository.toggle(
      surah: baqara,
      ayah: verse6,
      viewContext: BookmarkViewContext.juz,
      juzNumber: 1,
    );
    await Hive.close();

    final bookmarks = (await openRepository()).getAll();

    expect(bookmarks.map((b) => b.ayah.numberInSurah), [6, 5]);
    expect(bookmarks.first.surah.number, 2);
    expect(bookmarks.first.viewContext, BookmarkViewContext.juz);
    expect(bookmarks.first.juzNumber, 1);
    expect(bookmarks.last.viewContext, BookmarkViewContext.surah);
  });

  test('remove deletes only that bookmark', () async {
    final repository = await openRepository();
    for (final ayah in [verse5, verse6]) {
      await repository.toggle(
        surah: baqara,
        ayah: ayah,
        viewContext: BookmarkViewContext.surah,
      );
    }

    await repository.remove(
      repository.getAll().firstWhere((b) => b.ayah.numberInSurah == 5),
    );

    expect(repository.getAll().single.ayah.numberInSurah, 6);
  });
}
