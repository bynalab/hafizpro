import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_excerpt.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/ayah_card.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/share_image_sheet.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

class MockAudioCenter extends Mock implements AudioCenter {}

void main() {
  final surah = findSurahByNumber(112);

  Ayah ayah(int number) => Ayah(numberInSurah: number);

  /// Selects [words], from the first letter to the last.
  TextSelection select(String text, String words) {
    final start = text.indexOf(words);
    return TextSelection(
      baseOffset: start,
      extentOffset: start + words.length,
    );
  }

  group('A translation', () {
    const text = 'Say, He is Allah—One and Indivisible';

    String? wordsOf(TextSelection selection) => VerseExcerpt.ofTranslation(
          surah: surah,
          ayah: ayah(1),
          translation: text,
          selection: selection,
        )?.translation?.replaceAll('\u00A0', ' ');

    test('has "…" on the side where words are left out', () {
      expect(wordsOf(select(text, 'Say, He')), 'Say, He …');
      expect(wordsOf(select(text, 'He is')), '… He is …');
      expect(wordsOf(select(text, 'and Indivisible')), '… and Indivisible');
    });

    test('has no "…" when all of it is selected', () {
      expect(wordsOf(select(text, text)), text);
    });

    test('takes full words when a word is only partly selected', () {
      expect(wordsOf(select(text, 'e i')), '… He is …');
    });

    test('leaves out spaces at the ends of the selection', () {
      expect(wordsOf(select(text, ' is ')), '… is …');
    });

    test('ends a word at a long dash', () {
      expect(wordsOf(select(text, 'Alla')), '… Allah …');
    });

    test('is the same when selected backwards', () {
      expect(
        wordsOf(const TextSelection(baseOffset: 7, extentOffset: 5)),
        '… He …',
      );
    });

    test('needs at least one word', () {
      expect(wordsOf(select(text, ' ')), isNull);
    });

    test('keeps the reference to the full verse', () {
      final excerpt = VerseExcerpt.ofTranslation(
        surah: surah,
        ayah: ayah(3),
        translation: text,
        selection: select(text, 'Say'),
      )!;
      expect(excerpt.passage.reference, endsWith(' · 112:3'));
      expect(excerpt.arabic, isNull);
    });
  });

  group('Arabic in Mushaf', () {
    // Verses with their numbers between them, like on the page.
    const first = 'قل هو الله أحد';
    const second = 'الله الصمد';
    const page = '$first ﴿١﴾  $second ﴿٢﴾';
    final verses = [
      (ayah: ayah(1), arabic: first, start: 0),
      (ayah: ayah(2), arabic: second, start: page.indexOf(second)),
    ];

    VerseExcerpt? excerptOf(TextSelection selection) => VerseExcerpt.ofArabic(
          surah: surah,
          verses: verses,
          selection: selection,
        );

    test('from one verse has no verse number', () {
      final excerpt = excerptOf(select(page, 'هو'))!;
      expect(excerpt.arabic, '…\u00A0هو\u00A0…');
      expect(excerpt.passage.verseNumbers, '112:1');
    });

    test('from two verses has their numbers, and refers to both', () {
      final excerpt = excerptOf(select(page, 'أحد ﴿١﴾  الله'))!;
      expect(excerpt.arabic, '…\u00A0أحد ﴿١﴾ الله\u00A0… ﴿٢﴾');
      expect(excerpt.passage.verseNumbers, '112:1-2');
    });

    test('ignores a selected verse number', () {
      expect(excerptOf(select(page, '﴿١﴾')), isNull);
      expect(
        excerptOf(select(page, 'أحد ﴿١﴾'))!.passage.verseNumbers,
        '112:1',
      );
    });

    test('says when a selection is too long for one image', () {
      final long = 'كلمة ' * 300;
      final excerpt = VerseExcerpt.ofArabic(
        surah: surah,
        verses: [(ayah: ayah(1), arabic: long, start: 0)],
        selection: TextSelection(baseOffset: 0, extentOffset: long.length),
      )!;
      expect(excerpt.fitsInImage, isFalse);
      expect(excerptOf(select(page, page))!.fitsInImage, isTrue);
    });
  });

  group('Selecting text in a verse', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
    setUp(setupTestLocator);
    tearDown(tearDownTestLocator);

    Future<void> pumpCard(WidgetTester tester) async {
      final playing = ValueNotifier<int?>(null);
      final isPlaying = ValueNotifier(false);
      addTearDown(playing.dispose);
      addTearDown(isPlaying.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AyahCard(
                surah: surah,
                ayah: Ayah(
                  numberInSurah: 1,
                  text: 'قل هو الله أحد',
                  translation: 'Say, He is Allah',
                  transliteration: 'Qul huwa Allahu ahad',
                ),
                index: 0,
                playingIndexNotifier: playing,
                isPlayingNotifier: isPlaying,
                audioCenter: MockAudioCenter(),
                prefs: const ReadingPreferences(
                  showTranslation: true,
                  showTransliteration: true,
                  arabicFontSize: 24,
                  arabicFontFamily: 'Amiri',
                  trackingMode: 'off',
                ),
              ),
            ),
          ),
        ),
      );
    }

    /// Holds the first word of the text that contains [text].
    Future<void> holdFirstWord(WidgetTester tester, String text) async {
      final found = find.textContaining(text, findRichText: true).first;
      await tester.longPressAt(tester.getTopLeft(found) + const Offset(8, 8));
      await tester.pumpAndSettle();
    }

    testWidgets('shares the selected translation, without the Arabic',
        (tester) async {
      await pumpCard(tester);
      await holdFirstWord(tester, 'Say, He');
      await tester.tap(find.text('Share as image'));
      await tester.pumpAndSettle();

      expect(find.byType(ShareImageSheet), findsOneWidget);
      final image =
          tester.widget<VerseShareImage>(find.byType(VerseShareImage));
      expect(image.arabic, isNull);
      expect(image.translation!.single.text, 'Say,\u00A0…');
      expect(image.reference, endsWith(' · 112:1'));
      expect(find.text('Translation: Mustafa Khattab'), findsOneWidget);

      // The words are already chosen.
      expect(find.text('From'), findsNothing);
      expect(find.text('Both'), findsNothing);
    });

    testWidgets('shares every word of a selection that was dragged',
        (tester) async {
      await pumpCard(tester);
      final text = find.textContaining('Say, He', findRichText: true).first;
      final start = tester.getTopLeft(text) + const Offset(8, 8);

      final finger = await tester.startGesture(start);
      await tester.pump(const Duration(seconds: 1));
      await finger.moveBy(const Offset(40, 0));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.moveTo(tester.getTopRight(text) + const Offset(-2, 8));
      await tester.pump(const Duration(milliseconds: 200));
      await finger.up();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Share as image'));
      await tester.pumpAndSettle();
      final image =
          tester.widget<VerseShareImage>(find.byType(VerseShareImage));
      expect(image.translation!.single.text, 'Say, He is Allah');
    });

    testWidgets('has no image of the transliteration', (tester) async {
      await pumpCard(tester);
      await holdFirstWord(tester, 'Qul huwa');

      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Share as image'), findsNothing);
    });
  });
}
