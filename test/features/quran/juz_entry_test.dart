import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/bismillah.dart';

void main() {
  List<JuzEntry> entriesFor(int juzNumber) {
    final juz = findJuzByNumber(juzNumber);
    return buildJuzEntries(juz, [
      for (final range in juz.surahRanges())
        _withVerses(findSurahByNumber(range.surahNumber)),
    ]);
  }

  test('every juz has all its verses, numbered in order', () {
    var total = 0;
    for (final juz in juzList) {
      final ayahs = entriesFor(juz.number).whereType<JuzAyah>().toList();

      expect(ayahs, hasLength(juz.ayahCount), reason: 'juz ${juz.number}');
      expect([for (final ayah in ayahs) ayah.index],
          List.generate(ayahs.length, (i) => i));
      expect(ayahs.first.surah.number, juz.startSurah);
      expect(ayahs.first.ayah.numberInSurah, juz.startAyah);
      expect(ayahs.last.surah.number, juz.endSurah);
      expect(ayahs.last.ayah.numberInSurah, juz.endAyah);
      total += ayahs.length;
    }
    expect(total, 6236);
  });

  test('a surah starts with its title and bismillah', () {
    final [title, bismillah, verse, ...] = entriesFor(30);

    expect((title as JuzSurahTitle).title, findSurahByNumber(78).englishName);
    expect(bismillah, isA<JuzBismillah>());
    // The bismillah has its own row, so the first verse drops it.
    expect((verse as JuzAyah).displayArabic, 'verse 1');
  });

  test('a juz that starts inside a surah has no bismillah there', () {
    final entries = entriesFor(2);

    expect(entries[0], isA<JuzSurahTitle>());
    expect((entries[1] as JuzAyah).ayah.numberInSurah, 142);
  });

  test('Al-Fatihah and At-Tawbah get no bismillah row', () {
    expect(entriesFor(1)[1], isA<JuzAyah>());

    final juz10 = entriesFor(10);
    final tawbah = juz10.indexWhere((entry) =>
        entry is JuzSurahTitle &&
        entry.title == findSurahByNumber(9).englishName);
    expect(juz10[tawbah + 1], isA<JuzAyah>());
  });
}

Surah _withVerses(Surah surah) => surah.copyWith(
      ayahs: [
        for (var i = 1; i <= surah.numberOfAyahs; i++)
          Ayah(
            numberInSurah: i,
            text: i == 1 ? '${Bismillah.withTashkeel} verse 1' : 'verse $i',
          ),
      ],
    );
