import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

final bookmarkRepositoryProvider = Provider<BookmarkRepository>(
  (ref) => BookmarkRepository(getIt<IStorageService>()),
);

/// Saved verses. A verse has at most one bookmark, whichever reader saved it.
class BookmarkRepository {
  const BookmarkRepository(this._storage);

  final IStorageService _storage;

  /// All bookmarks, newest first.
  List<Bookmark> getAll() => _storage.getBookmarks();

  bool isBookmarked(Surah surah, Ayah ayah) =>
      _storage.isBookmarked(surah.number, ayah.numberInSurah);

  Future<void> remove(Bookmark bookmark) => _storage.removeBookmark(
        bookmark.surah.number,
        bookmark.ayah.numberInSurah,
      );

  /// Removes the verse's bookmark, or saves one that reopens in [viewContext].
  Future<void> toggle({
    required Surah surah,
    required Ayah ayah,
    required BookmarkViewContext viewContext,
    int? juzNumber,
  }) {
    final bookmark = Bookmark(
      surah: surah,
      ayah: ayah,
      juzNumber: juzNumber,
      viewContext: viewContext,
      timestamp: DateTime.now(),
    );

    return isBookmarked(surah, ayah)
        ? remove(bookmark)
        : _storage.addBookmark(bookmark);
  }
}
