import 'package:flutter/services.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_passage.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/quran_arabic_display.dart';

/// The Arabic of a verse, and where it starts in a text people can select.
typedef VerseInText = ({Ayah ayah, String arabic, int start});

/// The words people selected, to share as an image. Either Arabic or a
/// translation, because the app can't tell which words of one match the other.
///
/// Always whole words, with "…" where a verse has more.
class VerseExcerpt {
  const VerseExcerpt._({
    required this.passage,
    this.arabic,
    this.translation,
  });

  /// The full verses that the words come from.
  final VersePassage passage;
  final String? arabic;
  final String? translation;

  /// Null if [selection] has no words of [verses].
  static VerseExcerpt? ofArabic({
    required Surah surah,
    required List<VerseInText> verses,
    required TextSelection selection,
  }) {
    final parts = <({int verse, String words})>[];
    for (final (:ayah, :arabic, :start) in verses) {
      final words =
          _wholeWords(arabic, selection.start - start, selection.end - start);
      if (words != null) parts.add((verse: ayah.numberInSurah, words: words));
    }
    if (parts.isEmpty) return null;

    return VerseExcerpt._(
      passage: VersePassage(
        surah: surah,
        firstVerse: parts.first.verse,
        lastVerse: parts.last.verse,
      ),
      arabic: parts.length == 1
          ? parts.single.words
          : [
              for (final (:verse, :words) in parts)
                '$words ${QuranArabicDisplay.ayahNumberOrnament(verse)}',
            ].join(' '),
    );
  }

  /// Null if [selection] has no words.
  static VerseExcerpt? ofTranslation({
    required Surah surah,
    required Ayah ayah,
    required String translation,
    required TextSelection selection,
  }) {
    final words = _wholeWords(translation, selection.start, selection.end);
    if (words == null) return null;

    return VerseExcerpt._(
      passage: VersePassage(
        surah: surah,
        firstVerse: ayah.numberInSurah,
        lastVerse: ayah.numberInSurah,
      ),
      translation: words,
    );
  }

  /// Whether the text stays readable in one image. In Mushaf people can select
  /// a whole surah.
  bool get fitsInImage =>
      (arabic ?? translation)!.length <= VersePassage.maxLetters;

  static final _betweenWords = RegExp(r'[\s—]');

  static String? _wholeWords(String text, int from, int to) {
    var start = from.clamp(0, text.length);
    var end = to.clamp(0, text.length);

    while (start < end && _betweenWords.hasMatch(text[start])) {
      start++;
    }
    while (end > start && _betweenWords.hasMatch(text[end - 1])) {
      end--;
    }
    if (start == end) return null;

    while (start > 0 && !_betweenWords.hasMatch(text[start - 1])) {
      start--;
    }
    while (end < text.length && !_betweenWords.hasMatch(text[end])) {
      end++;
    }
    // Spaces that don't break, so "…" is never alone on a line.
    final before = start > 0 ? '…\u00A0' : '';
    final after = end < text.length ? '\u00A0…' : '';
    return '$before${text.substring(start, end)}$after';
  }
}
