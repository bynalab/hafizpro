import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';

@RoutePage()
class QuranReaderPage extends StatelessWidget {
  const QuranReaderPage({
    @PathParam() required this.surahNumber,
    @QueryParam('ayah') this.initialAyahNumber,
    super.key,
  });

  final int surahNumber;
  final int? initialAyahNumber;

  @override
  Widget build(BuildContext context) {
    final surah = findSurahByNumber(surahNumber);

    return QuranView(
      surah: surah,
      initialAyahNumber: initialAyahNumber?.clamp(1, surah.numberOfAyahs),
    );
  }
}
