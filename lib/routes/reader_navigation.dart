import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/routes/app_router.dart';

/// Opens the surah/juz readers through auto_route.
extension ReaderNavigation on BuildContext {
  StackRouter get _router => AutoRouter.of(this);

  Future<T?> pushSurahReader<T extends Object?>(
    Surah surah, {
    int? initialAyahNumber,
  }) {
    return _router.push(
      QuranReaderRoute(
        surahNumber: surah.number,
        initialAyahNumber: initialAyahNumber,
      ),
    );
  }

  Future<T?> pushJuzReader<T extends Object?>(
    JuzModel juz, {
    int? initialAyahIndex,
    int? initialSurahNumber,
    int? initialAyahNumber,
  }) {
    return _router.push(
      JuzReaderRoute(
        juzNumber: juz.number,
        initialAyahIndex: initialAyahIndex,
        initialSurahNumber: initialSurahNumber,
        initialAyahNumber: initialAyahNumber,
      ),
    );
  }

  /// Always starts a fresh reader, even when [surah] is already open.
  void replaceSurahReader(
    Surah surah, {
    int? initialAyahNumber,
  }) {
    _router.replace(
      QuranReaderRoute(
        key: UniqueKey(),
        surahNumber: surah.number,
        initialAyahNumber: initialAyahNumber,
      ),
    );
  }

  void replaceJuzReader(int juzNumber) {
    _router.replace(JuzReaderRoute(juzNumber: juzNumber));
  }
}
