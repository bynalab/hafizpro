import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';

@RoutePage()
class JuzReaderPage extends StatelessWidget {
  const JuzReaderPage({
    @PathParam() required this.juzNumber,
    this.initialAyahIndex,
    @QueryParam('surah') this.initialSurahNumber,
    @QueryParam('ayah') this.initialAyahNumber,
    super.key,
  });

  final int juzNumber;
  final int? initialAyahIndex;
  final int? initialSurahNumber;
  final int? initialAyahNumber;

  @override
  Widget build(BuildContext context) {
    final juz = findJuzByNumber(juzNumber);
    return JuzQuranView(
      juz: juz,
      initialAyahIndex: initialAyahIndex,
      initialSurahNumber: initialSurahNumber,
      initialAyahNumber: initialAyahNumber,
    );
  }
}
