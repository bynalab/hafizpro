import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_verses_on_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  const versesPerPage = 20;

  /// Two surahs, one Mushaf page each. Each page is taller than the screen.
  final lines = [
    for (var i = 0; i < versesPerPage * 2; i++)
      MushafVerseLine(
        surah: findSurahByNumber(i < versesPerPage ? 78 : 79),
        ayah: Ayah(
          numberInSurah: i % versesPerPage + 1,
          text: '',
          page: i < versesPerPage ? 582 : 583,
        ),
        displayArabic: 'start$i ${'word ' * 12}end$i',
        playingIndex: i,
      ),
  ];

  Widget panel(
    PageController pages,
    ValueNotifier<int?> current,
    bool showSurahBoundaries,
    double fontSize,
  ) =>
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: QuranMushafPanel(
            lines: lines,
            slices: buildMushafSlicesForSurah([for (final l in lines) l.ayah]),
            versesOnScreen: MushafVersesOnScreen(),
            pageController: pages,
            prefs: ReadingPreferences(
              showTranslation: false,
              showTransliteration: false,
              arabicFontSize: fontSize,
              arabicFontFamily: 'Amiri',
              trackingMode: 'off',
            ),
            onPageChanged: (_) {},
            playingIndexNotifier: current,
            currentBismillah: ValueNotifier(null),
            onPlayFrom: (_) {},
            dark: false,
            contentBottomInset: 0,
            showSurahBoundaries: showSurahBoundaries,
          ),
        ),
      );

  Future<PageController> openPanel(
    WidgetTester tester,
    ValueNotifier<int?> current, {
    bool showSurahBoundaries = false,
    double fontSize = 25,
  }) async {
    final pages = PageController(
      initialPage: (current.value ?? 0) ~/ versesPerPage,
    );
    addTearDown(pages.dispose);
    addTearDown(current.dispose);

    await tester.pumpWidget(
      panel(pages, current, showSurahBoundaries, fontSize),
    );
    await tester.pumpAndSettle();
    return pages;
  }

  /// The top and bottom of a verse, relative to the visible part of its page.
  (double, double, double) verseOnPage(WidgetTester tester, int index) {
    final text = tester.allRenderObjects
        .whereType<RenderEditable>()
        .firstWhere((e) => e.plainText.contains('start$index '));
    final start = text.plainText.indexOf('start$index ');
    final end = text.plainText.indexOf('end$index') + 'end$index'.length;
    final boxes = text.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
    );
    final page = RenderAbstractViewport.of(text) as RenderBox;
    double y(double dy) => text.localToGlobal(Offset(0, dy), ancestor: page).dy;
    return (y(boxes.first.top), y(boxes.last.bottom), page.size.height);
  }

  void expectFullyVisible(WidgetTester tester, int index) {
    final (top, bottom, height) = verseOnPage(tester, index);
    expect(top, greaterThanOrEqualTo(0));
    expect(bottom, lessThanOrEqualTo(height));
  }

  for (final juz in [false, true]) {
    final reader = juz ? 'juz' : 'surah';

    testWidgets('$reader page opens at the current verse', (tester) async {
      await openPanel(tester, ValueNotifier(15), showSurahBoundaries: juz);

      expectFullyVisible(tester, 15);
    });

    testWidgets('$reader page follows the current verse down and back up',
        (tester) async {
      final current = ValueNotifier<int?>(0);
      await openPanel(tester, current, showSurahBoundaries: juz);

      for (final index in [6, 7, 19, 2]) {
        current.value = index;
        await tester.pumpAndSettle();
        expectFullyVisible(tester, index);
      }
    });

    testWidgets('$reader scrolls after turning to another page',
        (tester) async {
      final current = ValueNotifier<int?>(0);
      final pages = await openPanel(tester, current, showSurahBoundaries: juz);

      current.value = 35;
      pages.animateToPage(
        1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
      await tester.pumpAndSettle();

      expect(pages.page, 1);
      expectFullyVisible(tester, 35);
    });
  }

  testWidgets('keeps the current verse in view at every text size',
      (tester) async {
    final current = ValueNotifier<int?>(12);
    final pages = await openPanel(tester, current, fontSize: 18);
    expectFullyVisible(tester, 12);

    await tester.pumpWidget(panel(pages, current, false, 30));
    await tester.pumpAndSettle();
    expectFullyVisible(tester, 12);
  });

  // The same happens when the Arabic font loads after the page has opened.
  testWidgets('keeps the current verse in view when the text changes height',
      (tester) async {
    addTearDown(tester.view.reset);
    await openPanel(tester, ValueNotifier(12));
    expectFullyVisible(tester, 12);

    tester.view.physicalSize = tester.view.physicalSize * 0.7;
    await tester.pumpAndSettle();
    expectFullyVisible(tester, 12);
  });

  testWidgets('a verse taller than the screen starts at the top',
      (tester) async {
    final current = ValueNotifier<int?>(0);
    await openPanel(tester, current, fontSize: 60);

    current.value = 10;
    await tester.pumpAndSettle();

    final (top, bottom, height) = verseOnPage(tester, 10);
    expect(bottom - top, greaterThan(height));
    expect(top, closeTo(0, 1));
  });

  testWidgets('keeps the selected words while the audio moves on',
      (tester) async {
    // Text only loses its selection while the app is open.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final current = ValueNotifier<int?>(0);
    await openPanel(tester, current);
    final (before, _, _) = verseOnPage(tester, 0);
    await tester.longPressAt(const Offset(400, 200));
    await tester.pumpAndSettle();
    expect(find.text('Play from here'), findsOneWidget);

    for (final index in [1, 15]) {
      current.value = index;
      await tester.pumpAndSettle();
      expect(find.text('Play from here'), findsOneWidget);
      expect(verseOnPage(tester, 0).$1, before);
    }

    await tester.tap(find.text('Play from here'));
    await tester.pumpAndSettle();
    current.value = 16;
    await tester.pumpAndSettle();
    expectFullyVisible(tester, 16);
  });

  testWidgets('does not move when the verse is already visible',
      (tester) async {
    final current = ValueNotifier<int?>(0);
    await openPanel(tester, current, fontSize: 18);
    expectFullyVisible(tester, 1);
    final (before, _, _) = verseOnPage(tester, 0);

    current.value = 1;
    await tester.pumpAndSettle();

    expectFullyVisible(tester, 1);
    expect(verseOnPage(tester, 0).$1, before);
  });
}
