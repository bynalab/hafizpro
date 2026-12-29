import 'package:hafiz_test/model/bookmark.model.dart';

/// A verse, and the reader it was open in.
class ReadingPlace {
  const ReadingPlace({
    required this.surahNumber,
    required this.ayahNumber,
    this.juzNumber,
  });

  final int surahNumber;
  final int ayahNumber;

  /// Set when it was open in the juz reader.
  final int? juzNumber;

  ReadingPlace.fromBookmark(Bookmark bookmark)
      : surahNumber = bookmark.surah.number,
        ayahNumber = bookmark.ayah.numberInSurah,
        juzNumber = bookmark.viewContext == BookmarkViewContext.juz
            ? bookmark.juzNumber
            : null;

  ReadingPlace.fromJson(Map<String, dynamic> json)
      : surahNumber = json['surah'] as int,
        ayahNumber = json['ayah'] as int,
        juzNumber = json['juz'] as int?;

  Map<String, dynamic> toJson() => {
        'surah': surahNumber,
        'ayah': ayahNumber,
        'juz': juzNumber,
      };
}
