import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_surah_tile.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/surah.model.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<List<String>> pumpTile(
    WidgetTester tester, {
    bool isDownloaded = false,
    bool isDeleting = false,
    double? progress,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DownloadSurahTile(
            surah: Surah(number: 1, englishName: 'Al-Faatiha'),
            isDownloaded: isDownloaded,
            isDeleting: isDeleting,
            progress: progress,
            onDownload: () => taps.add('download'),
            onCancel: () => taps.add('cancel'),
            onDelete: () => taps.add('delete'),
          ),
        ),
      ),
    );
    return taps;
  }

  testWidgets('offers a download when the surah is not saved', (tester) async {
    final taps = await pumpTile(tester);

    await tester.tap(find.byType(IconButton));

    expect(taps, ['download']);
  });

  testWidgets('shows progress and cancel while downloading', (tester) async {
    final taps = await pumpTile(tester, progress: 0.42);

    expect(find.text('42%'), findsOneWidget);
    await tester.tap(find.byType(IconButton));

    expect(taps, ['cancel']);
  });

  testWidgets('offers delete once downloaded', (tester) async {
    final taps = await pumpTile(tester, isDownloaded: true);

    await tester.tap(find.byType(IconButton));

    expect(taps, ['delete']);
  });

  testWidgets('shows a spinner instead of a button while deleting',
      (tester) async {
    await pumpTile(tester, isDownloaded: true, isDeleting: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });
}
