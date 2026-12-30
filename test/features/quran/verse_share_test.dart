import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_passage.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_sheet.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_stepper.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/bismillah.dart';

import '../../test_helper.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(setupTestLocator);
  tearDown(tearDownTestLocator);

  /// Surah 2 with ten short verses, unless [lengths] says how long each one is.
  Surah surahWith({List<int>? lengths, bool translated = true}) {
    final verses = lengths ?? List.filled(10, 1);
    return findSurahByNumber(2).copyWith(
      ayahs: [
        for (final (i, length) in verses.indexed)
          Ayah(
            numberInSurah: i + 1,
            text: 'ب' * length,
            translation: translated ? 'meaning ${i + 1}' : null,
          ),
      ],
    );
  }

  VersePassage passage(Surah surah, int first, int last) =>
      VersePassage(surah: surah, firstVerse: first, lastVerse: last);

  group('VersePassage', () {
    test('one verse has no verse number in its text', () {
      final verse = passage(surahWith(), 5, 5);

      expect(verse.verseNumbers, '2:5');
      expect(verse.arabic, 'ب');
      expect(verse.translation, [(number: null, text: 'meaning 5')]);
    });

    test('several verses are numbered, in both texts', () {
      final verses = passage(surahWith(), 5, 6);

      expect(verses.verseNumbers, '2:5-6');
      expect(verses.arabic, 'ب ﴿٥﴾ ب ﴿٦﴾');
      expect(verses.translation, [
        (number: 5, text: 'meaning 5'),
        (number: 6, text: 'meaning 6'),
      ]);
    });

    test('leaves the bismillah out of verse 1', () {
      final surah = findSurahByNumber(112).copyWith(
        ayahs: [Ayah(numberInSurah: 1, text: '${Bismillah.withTashkeel} قل')],
      );

      expect(passage(surah, 1, 1).arabic, 'قل');
    });

    test('a long verse fits alone, but not with another one', () {
      final surah = surahWith(lengths: [2000, 1]);

      expect(passage(surah, 1, 1).fitsInImage, isTrue);
      expect(passage(surah, 1, 2).fitsInImage, isFalse);
    });
  });

  test('adds the verse before or after, up to the ends of the surah', () {
    final surah = surahWith();

    expect(passage(surah, 5, 5).withVerseBefore?.verseNumbers, '2:4-5');
    expect(passage(surah, 5, 5).withVerseAfter?.verseNumbers, '2:5-6');
    expect(passage(surah, 1, 2).withVerseBefore, isNull);
    expect(passage(surah, 9, 10).withVerseAfter, isNull);
  });

  test('is full only when no verse can be added on either side', () {
    final surah = surahWith(lengths: [1000, 500, 1]);

    expect(passage(surah, 2, 2).isFull, isFalse);
    expect(passage(surah, 2, 3).isFull, isTrue);
    expect(passage(surahWith(), 1, 10).isFull, isFalse);
  });

  group('VerseShareSheet', () {
    Future<void> openSheet(
      WidgetTester tester, {
      required Surah surah,
      int verse = 5,
      bool showTranslation = true,
      Size size = const Size(411, 914),
    }) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => VerseShareSheet(
                    surah: surah,
                    verse: verse,
                    showTranslation: showTranslation,
                  ).openBottomSheet(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    VerseShareImage image(WidgetTester tester) =>
        tester.widget(find.byType(VerseShareImage));

    Finder button(String label, IconData icon) => find.descendant(
          of: find.widgetWithText(VerseStepper, label),
          matching: find.widgetWithIcon(IconButton, icon),
        );
    Finder minus(String label) => button(label, Icons.remove_rounded);
    Finder plus(String label) => button(label, Icons.add_rounded);

    bool isOn(WidgetTester tester, Finder button) =>
        tester.widget<IconButton>(button).onPressed != null;

    Future<void> tap(WidgetTester tester, Finder button) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('starts with the tapped verse, like the reader shows it',
        (tester) async {
      await openSheet(tester, surah: surahWith());
      expect(image(tester).reference, endsWith(' · 2:5'));
      expect(image(tester).arabic, isNotNull);
      expect(find.text('meaning 5'), findsOneWidget);
    });

    testWidgets('starts with Arabic when the reader hides the translation',
        (tester) async {
      await openSheet(tester, surah: surahWith(), showTranslation: false);
      expect(image(tester).arabic, isNotNull);
      expect(image(tester).translation, isNull);
    });

    testWidgets('From and To change the verses in the image', (tester) async {
      await openSheet(tester, surah: surahWith());
      expect(find.textContaining('choose the first and last'), findsOneWidget);

      // From can't go past To.
      expect(isOn(tester, plus('From')), isFalse);
      expect(isOn(tester, minus('To')), isFalse);

      await tap(tester, minus('From'));
      await tap(tester, plus('To'));
      expect(image(tester).reference, endsWith(' · 2:4-6'));
      expect(find.textContaining('4\u00A0meaning 4'), findsOneWidget);

      await tap(tester, plus('From'));
      await tap(tester, minus('To'));
      expect(image(tester).reference, endsWith(' · 2:5'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('shares only the Arabic or only the translation',
        (tester) async {
      await openSheet(tester, surah: surahWith());

      await tester.tap(find.text('Arabic'));
      await tester.pumpAndSettle();
      expect(image(tester).arabic, isNotNull);
      expect(image(tester).translation, isNull);

      await tester.tap(find.text('Translation'));
      await tester.pumpAndSettle();
      expect(image(tester).arabic, isNull);
      expect(find.text('meaning 5'), findsOneWidget);
      expect(find.text('Translation: Mustafa Khattab'), findsOneWidget);
    });

    testWidgets('has no choice of text without a translation', (tester) async {
      await openSheet(tester, surah: surahWith(translated: false));
      expect(find.text('Both'), findsNothing);
      expect(image(tester).arabic, isNotNull);
    });

    testWidgets('stops at the end of the surah, without a message',
        (tester) async {
      await openSheet(tester, surah: surahWith(), verse: 10);
      expect(isOn(tester, plus('To')), isFalse);
      expect(isOn(tester, minus('From')), isTrue);
      expect(find.textContaining('as much as fits'), findsNothing);
    });

    testWidgets('says when no more verses fit', (tester) async {
      await openSheet(
        tester,
        surah: surahWith(lengths: [500, 500, 500]),
        verse: 2,
      );
      expect(find.textContaining('as much as fits'), findsNothing);

      await tap(tester, plus('To'));
      expect(isOn(tester, plus('To')), isFalse);
      expect(isOn(tester, minus('From')), isFalse);
      expect(find.textContaining('as much as fits'), findsOneWidget);
    });

    testWidgets('fits on a small phone', (tester) async {
      await openSheet(
        tester,
        surah: surahWith(),
        size: const Size(320, 568),
      );
      await tap(tester, plus('To'));
      expect(find.text('Share').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    group('Share', () {
      const paths = MethodChannel('plugins.flutter.io/path_provider');
      const share = MethodChannel('dev.fluttercommunity.plus/share');
      late Directory folder;

      /// What people did in the phone's share menu. Empty if they closed it.
      late String answer;
      MethodCall? shared;

      setUp(() {
        folder = Directory.systemTemp.createTempSync('verse_share');
        shared = null;
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              ..setMockMethodCallHandler(paths, (_) async => folder.path)
              ..setMockMethodCallHandler(share, (call) async {
                shared = call;
                return answer;
              });
        addTearDown(() {
          messenger
            ..setMockMethodCallHandler(paths, null)
            ..setMockMethodCallHandler(share, null);
          folder.deleteSync(recursive: true);
        });
      });

      Future<void> tapShare(WidgetTester tester) async {
        await tester.runAsync(() async {
          await tester.tap(find.text('Share'));
          for (var i = 0; i < 100 && shared == null; i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        });
        await tester.pumpAndSettle();
      }

      testWidgets('saves the whole image, even the part scrolled out of view',
          (tester) async {
        answer = 'some.app';
        await openSheet(tester, surah: surahWith(lengths: [6000]), verse: 1);
        final size = tester.getSize(find.byType(VerseShareImage));
        expect(size.height, greaterThan(914));

        await tapShare(tester);

        final arguments = shared!.arguments as Map;
        expect(arguments['text'], contains('· 2:1\n'));
        final file = File((arguments['paths'] as List).single as String);
        await tester.runAsync(() async {
          final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
          final image = (await codec.getNextFrame()).image;
          expect(image.width, 1080);
          expect(image.height, (size.height * 3).ceil());

          // Drawn all the way down, in the middle of the last row but 30.
          final pixels = (await image.toByteData())!;
          final offset = ((image.height - 30) * image.width + 540) * 4;
          expect(pixels.getUint8(offset + 3), 255);
        });
        expect(find.byType(VerseShareSheet), findsNothing);
      });

      testWidgets('stays open when the share menu is closed', (tester) async {
        answer = '';
        await openSheet(tester, surah: surahWith());
        await tapShare(tester);

        expect(shared, isNotNull);
        expect(find.byType(VerseShareSheet), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                  find.byWidgetPredicate((widget) => widget is FilledButton))
              .onPressed,
          isNotNull,
        );
      });
    });
  });
}
