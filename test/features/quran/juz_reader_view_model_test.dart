import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';

void main() {
  test('resolveInitialPlayingIndexFromArgs finds surah/ayah global index', () {
    const entries = [
      JuzEntryRef(
        globalAyahIndex: 5,
        surahNumber: 2,
        ayahNumberInSurah: 10,
        isAyah: true,
      ),
    ];

    final idx = JuzReaderViewModel.resolveInitialPlayingIndexFromArgs(
      initialSurahNumber: 2,
      initialAyahNumber: 10,
      entries: entries,
    );

    expect(idx, 5);
  });

  test('resolveInitialPlayingIndexFromArgs prefers explicit ayah index', () {
    expect(
      JuzReaderViewModel.resolveInitialPlayingIndexFromArgs(
        initialAyahIndex: 3,
        initialSurahNumber: 2,
        initialAyahNumber: 10,
        entries: const [],
      ),
      3,
    );
  });
}
