import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_resume_banner.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('continues from the verse or dismisses', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ReaderResumeBanner(
            ayahNumber: 12,
            onContinue: () => taps.add('continue'),
            onDismiss: () => taps.add('dismiss'),
          ),
        ),
      ),
    );

    expect(find.textContaining('12'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.tap(find.byIcon(Icons.close_rounded));

    expect(taps, ['continue', 'dismiss']);
  });
}
