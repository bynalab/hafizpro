import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/quran_arabic_display.dart';

/// The translation of a verse. The number is null when it's the only one.
typedef VerseTranslation = ({int? number, String text});

/// One or more verses in a row, from one surah, to share as one image.
class VersePassage {
  const VersePassage({
    required this.surah,
    required this.firstVerse,
    required this.lastVerse,
  });

  /// With all its verses.
  final Surah surah;

  /// Verse numbers, starting at 1. Both are included.
  final int firstVerse;
  final int lastVerse;

  /// About the length of 2:282, the longest verse.
  static const maxLetters = 1230;

  List<Ayah> get _ayahs => surah.ayahs.sublist(firstVerse - 1, lastVerse);

  bool get _isOneVerse => firstVerse == lastVerse;

  /// Whether the text stays readable in one image. A single verse always fits.
  bool get fitsInImage {
    if (_isOneVerse) return true;
    var arabic = 0;
    var translation = 0;
    for (final ayah in _ayahs) {
      arabic += ayah.text.length;
      translation += ayah.translation?.length ?? 0;
    }
    return arabic <= maxLetters && translation <= maxLetters;
  }

  /// Such as `2:255` or `2:255-257`.
  String get verseNumbers => _isOneVerse
      ? '${surah.number}:$firstVerse'
      : '${surah.number}:$firstVerse-$lastVerse';

  /// Such as `Al-Baqara · 2:255-257`.
  String get reference => '${surah.englishName} · $verseNumbers';

  /// The Arabic, with a number after each verse when there are several.
  String get arabic => [
        for (final ayah in _ayahs)
          _isOneVerse
              ? _arabicOf(ayah)
              : '${_arabicOf(ayah)} ${QuranArabicDisplay.ayahNumberOrnament(ayah.numberInSurah)}',
      ].join(' ');

  /// The translation of each verse. Null if a verse has none.
  List<VerseTranslation>? get translation {
    final verses = <VerseTranslation>[];
    for (final ayah in _ayahs) {
      final text = ayah.translation?.trim() ?? '';
      if (text.isEmpty) return null;
      verses.add((number: _isOneVerse ? null : ayah.numberInSurah, text: text));
    }
    return verses;
  }

  /// The image has no separate bismillah line, so leave it out of verse 1 like
  /// the reader does.
  String _arabicOf(Ayah ayah) => QuranArabicDisplay.forCard(
        ayah.numberInSurah == 1 && Bismillah.shouldShow(surah.number)
            ? Bismillah.trimLeadingForDisplay(ayah.text)
            : ayah.text,
      );

  /// With the verse before it too. Null if there is none, or it doesn't fit.
  VersePassage? get withVerseBefore {
    if (firstVerse == 1) return null;
    final longer = copyWith(firstVerse: firstVerse - 1);
    return longer.fitsInImage ? longer : null;
  }

  /// With the verse after it too. Null if there is none, or it doesn't fit.
  VersePassage? get withVerseAfter {
    if (lastVerse == surah.ayahs.length) return null;
    final longer = copyWith(lastVerse: lastVerse + 1);
    return longer.fitsInImage ? longer : null;
  }

  /// Whether the surah has more verses, but none can be added.
  bool get isFull {
    final isWholeSurah = firstVerse == 1 && lastVerse == surah.ayahs.length;
    return !isWholeSurah && withVerseBefore == null && withVerseAfter == null;
  }

  VersePassage copyWith({int? firstVerse, int? lastVerse}) => VersePassage(
        surah: surah,
        firstVerse: firstVerse ?? this.firstVerse,
        lastVerse: lastVerse ?? this.lastVerse,
      );
}
