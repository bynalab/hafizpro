import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/bismillah.dart';

/// One row in the juz list.
sealed class JuzEntry {
  const JuzEntry();
}

/// Marks where a surah starts in the juz.
class JuzSurahTitle extends JuzEntry {
  const JuzSurahTitle(this.title);

  final String title;
}

class JuzBismillah extends JuzEntry {
  const JuzBismillah({required this.verseIndex});

  /// The verse it comes before.
  final int verseIndex;
}

class JuzAyah extends JuzEntry {
  const JuzAyah({
    required this.index,
    required this.surah,
    required this.ayah,
    required this.displayArabic,
  });

  /// Position among the verses of the juz, starting at 0. Audio uses it too.
  final int index;
  final Surah surah;
  final Ayah ayah;

  /// Arabic shown in the card (e.g. bismillah trimmed for first ayah).
  final String displayArabic;
}

/// Lists the rows of [juz]. [surahs] are its surahs, in order, with all verses.
List<JuzEntry> buildJuzEntries(JuzModel juz, List<Surah> surahs) {
  final entries = <JuzEntry>[];
  var index = 0;

  for (final (i, range) in juz.surahRanges().indexed) {
    final surah = surahs[i];
    final first = range.startAyah;
    final last = (range.endAyah ?? surah.numberOfAyahs)
        .clamp(0, surah.ayahs.length)
        .toInt();
    if (first < 1 || last < first) continue;

    final showBismillah = first == 1 && Bismillah.shouldShow(range.surahNumber);

    entries.add(JuzSurahTitle(surah.englishName));
    if (showBismillah) entries.add(JuzBismillah(verseIndex: index));

    for (final ayah in surah.ayahs.sublist(first - 1, last)) {
      final isFirstVerse = ayah == surah.ayahs.first;
      entries.add(
        JuzAyah(
          index: index++,
          surah: surah,
          ayah: ayah,
          displayArabic: showBismillah && isFirstVerse
              ? Bismillah.trimLeadingForDisplay(ayah.text)
              : ayah.text,
        ),
      );
    }
  }

  return entries;
}
