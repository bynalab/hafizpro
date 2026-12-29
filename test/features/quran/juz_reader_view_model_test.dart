import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/model/ayah.model.dart';

void main() {
  test('resolveInitialPlayingIndexFromArgs finds surah/ayah global index', () {
    final ayahs = [
      JuzAyah(
        index: 5,
        surah: findSurahByNumber(2),
        ayah: Ayah(numberInSurah: 10),
        displayArabic: '',
      ),
    ];

    final idx = JuzReaderViewModel.resolveInitialPlayingIndexFromArgs(
      initialSurahNumber: 2,
      initialAyahNumber: 10,
      ayahs: ayahs,
    );

    expect(idx, 5);
  });

  test('resolveInitialPlayingIndexFromArgs prefers explicit ayah index', () {
    expect(
      JuzReaderViewModel.resolveInitialPlayingIndexFromArgs(
        initialAyahIndex: 3,
        initialSurahNumber: 2,
        initialAyahNumber: 10,
        ayahs: const [],
      ),
      3,
    );
  });
}
