import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/ayah_finder/presentation/screens/ayah_finder_page.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/quran_search_service.dart';
import 'package:hafiz_test/services/recitation_verification_service.dart';
import 'package:mocktail/mocktail.dart';

class MockQuranSearchService extends Mock implements QuranSearchService {}

class MockRecitationService extends Mock
    implements RecitationVerificationService {}

void main() {
  final getIt = GetIt.instance;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  tearDown(getIt.reset);

  testWidgets('waits for the text, then shows matches for what was heard',
      (tester) async {
    final loading = Completer<void>();
    var isLoaded = false;
    final search = MockQuranSearchService();
    when(search.init).thenAnswer((_) => loading.future);
    when(() => search.search(any())).thenAnswer(
      (call) => isLoaded && call.positionalArguments.first == 'heard'
          ? [
              QuranSearchResult(
                surahNumber: 112,
                ayahNumber: 1,
                originalText: 'text',
                normalizedText: 'text',
                score: 1,
              ),
            ]
          : [],
    );
    final speech = MockRecitationService();
    when(() => speech.startListening(any())).thenAnswer((call) async {
      (call.positionalArguments.first as void Function(String))('heard');
      return ListenStart.listening;
    });
    when(speech.stopListening).thenAnswer((_) async {});
    getIt
      ..registerSingleton<QuranSearchService>(search)
      ..registerSingleton<RecitationVerificationService>(speech);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AyahFinderPage(),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byIcon(Icons.touch_app_rounded).first);
    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    isLoaded = true;
    loading.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('112:1'), findsOneWidget);
  });

  testWidgets('turns the microphone off when leaving, and says when refused',
      (tester) async {
    final search = MockQuranSearchService();
    when(search.init).thenAnswer((_) async {});
    when(() => search.search(any())).thenReturn([]);
    final speech = MockRecitationService();
    when(() => speech.startListening(any()))
        .thenAnswer((_) async => ListenStart.notAllowed);
    when(speech.stopListening).thenAnswer((_) async {});
    getIt
      ..registerSingleton<QuranSearchService>(search)
      ..registerSingleton<RecitationVerificationService>(speech);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AyahFinderPage(),
      ),
    );
    await tester.tap(find.byType(InkWell).first);
    await tester.pump();
    await tester.pump();
    expect(find.text('Tap to identify Ayah'), findsOneWidget);
    expect(find.textContaining('Allow the microphone'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    verify(speech.stopListening).called(1);
  });
}
