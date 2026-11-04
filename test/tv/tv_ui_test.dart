import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/tv/tv_device.dart';
import 'package:hafiz_test/tv/tv_home_screen.dart';
import 'package:hafiz_test/tv/tv_quran_reader.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _MockStorage extends Mock implements IStorageService {}

class _MockAudioCenter extends Mock implements AudioCenter {}

class _MockAudioPlayer extends Mock implements AudioPlayer {}

class _MockSurahServices extends Mock implements SurahServices {}

Surah _surah(int number, {int ayahs = 10}) => Surah(
      number: number,
      name: 'سُورَةُ اختبار',
      englishName: 'Surah $number',
      numberOfAyahs: ayahs,
      ayahs: [
        for (var i = 1; i <= ayahs; i++)
          Ayah(
            number: i,
            numberInSurah: i,
            text: 'آية رقم $i',
            audio: 'https://example.com/$number/$i.mp3',
            translation: 'Translation $i',
          ),
      ],
    );

void main() {
  late _MockStorage storage;
  late _MockAudioCenter audioCenter;
  late _MockSurahServices surahServices;
  final ints = <String, int>{};
  final strings = <String, String>{};

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    registerFallbackValue(Surah());
    registerFallbackValue(Bookmark(
      surah: Surah(),
      ayah: Ayah(),
      viewContext: BookmarkViewContext.surah,
      timestamp: DateTime(2026),
    ));
  });

  setUp(() async {
    await GetIt.instance.reset();
    ints.clear();
    strings.clear();

    storage = _MockStorage();
    when(() => storage.getBookmarks()).thenReturn([]);
    when(() => storage.getReciterId()).thenReturn('unknown');
    when(() => storage.getInt(any())).thenAnswer(
      (i) => ints[i.positionalArguments.first as String],
    );
    when(() => storage.setInt(any(), any())).thenAnswer((i) async {
      ints[i.positionalArguments[0] as String] =
          i.positionalArguments[1] as int;
      return true;
    });
    when(() => storage.getString(any())).thenAnswer(
      (i) => strings[i.positionalArguments.first as String],
    );
    when(() => storage.setString(any(), any())).thenAnswer((i) async {
      strings[i.positionalArguments[0] as String] =
          i.positionalArguments[1] as String;
      return true;
    });
    when(() => storage.isBookmarked(any(), any())).thenReturn(false);
    when(() => storage.addBookmark(any())).thenAnswer((_) async {});
    when(() => storage.getProgressTrackingMode()).thenReturn('off');
    when(() => storage.getSurahReadCount(any())).thenReturn(0);

    final player = _MockAudioPlayer();
    when(() => player.playerStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.currentIndexStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.playing).thenReturn(false);

    audioCenter = _MockAudioCenter();
    when(() => audioCenter.audioPlayer).thenReturn(player);
    when(() => audioCenter.isCurrentSurah(any())).thenReturn(false);
    when(() => audioCenter.playbackOwner).thenReturn(PlaybackOwner.reading);
    when(() => audioCenter.currentSurahNumber).thenReturn(null);
    when(() => audioCenter.playFromAyahIndex(any(), any()))
        .thenAnswer((_) async {});
    when(() => audioCenter.toggleSurah(
          any(),
          startIndex: any(named: 'startIndex'),
        )).thenAnswer((_) async {});

    surahServices = _MockSurahServices();
    when(() => surahServices.getSurah(any())).thenAnswer(
      (i) async => _surah(i.positionalArguments.first as int),
    );

    GetIt.instance
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioCenter>(audioCenter)
      ..registerSingleton<SurahServices>(surahServices);
  });

  Future<void> pumpTv(
    WidgetTester tester,
    Widget home, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      theme: ThemeData.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ));
    await tester.pumpAndSettle();
  }

  FocusNode? primary() => FocusManager.instance.primaryFocus;

  group('TvHomeScreen', () {
    testWidgets('D-pad right then OK opens the second surah', (tester) async {
      await pumpTv(tester, const TvHomeScreen());

      expect(find.text('Surah List'), findsOneWidget);
      expect(find.text('Al-Faatiha'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();

      expect(find.byType(TvQuranReader), findsOneWidget);
      expect(find.text('2. Surah 2'), findsOneWidget);
    });

    testWidgets('resume card is focused first and reopens the saved verse',
        (tester) async {
      ints['tv_last_read_surah_v1'] = 36;
      ints['tv_last_read_ayah_v1'] = 5;
      await pumpTv(tester, const TvHomeScreen());

      expect(find.text('Continue reading'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();

      expect(find.text('36. Surah 36'), findsOneWidget);
      expect(find.text('Verse 5 / 10'), findsOneWidget);
    });

    testWidgets('lists bookmarks', (tester) async {
      when(() => storage.getBookmarks()).thenReturn([
        Bookmark(
          surah: _surah(18),
          ayah: Ayah(numberInSurah: 10),
          viewContext: BookmarkViewContext.surah,
          timestamp: DateTime(2026),
        ),
      ]);
      await pumpTv(tester, const TvHomeScreen());

      expect(find.text('Bookmarks'), findsOneWidget);
      expect(find.text('Surah 18'), findsOneWidget);
    });
  });

  group('TvQuranReader', () {
    testWidgets('Up/Down moves the verse cursor and OK plays from it',
        (tester) async {
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));

      expect(primary()?.debugLabel, 'tv-verse-list');
      expect(find.text('Verse 1 / 10'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(find.text('Verse 3 / 10'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(find.text('Verse 2 / 10'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      verify(() => audioCenter.playFromAyahIndex(any(), 1)).called(1);
    });

    testWidgets('focus mode shows the current verse and Up/Down changes it',
        (tester) async {
      strings[quranReaderViewModeKey] =
          QuranReaderViewMode.verseFocus.storageValue;
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));

      expect(find.textContaining('آية رقم 1'), findsOneWidget);
      expect(find.textContaining('آية رقم 2'), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(find.textContaining('آية رقم 2'), findsOneWidget);
      expect(find.textContaining('آية رقم 1'), findsNothing);

      await tester.ensureVisible(find.text('List'));
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(strings[quranReaderViewModeKey],
          QuranReaderViewMode.normal.storageValue);
      expect(find.byType(ScrollablePositionedList), findsOneWidget);
    });

    testWidgets('full screen OK toggles playback and Back keeps it playing',
        (tester) async {
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));

      await tester.tap(find.text('Full screen'));
      await tester.pumpAndSettle();
      expect(find.text('Bookmark verse'), findsNothing);
      expect(find.text('OK plays or pauses. Back returns.'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      verify(() => audioCenter.toggleSurah(any(), startIndex: 0)).called(1);
      verifyNever(() => audioCenter.playFromAyahIndex(any(), any()));

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      await navigator.maybePop();
      await tester.pumpAndSettle();

      expect(find.byType(TvQuranReader), findsOneWidget);
      expect(find.text('Bookmark verse'), findsOneWidget);
      expect(find.text('OK plays or pauses. Back returns.'), findsNothing);
    });

    testWidgets('Left moves focus from the verses to the control rail',
        (tester) async {
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));
      expect(primary()?.debugLabel, 'tv-verse-list');

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      expect(primary()?.debugLabel, isNot('tv-verse-list'));
      expect(primary(), isNotNull);
    });

    testWidgets('remote play/pause key starts the surah', (tester) async {
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));

      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
      await tester.pumpAndSettle();

      verify(() => audioCenter.toggleSurah(any(), startIndex: 0)).called(1);
    });

    testWidgets('bookmarks the cursor verse and enlarges text', (tester) async {
      await pumpTv(tester, TvQuranReader(surah: _surah(1)));

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bookmark verse'));
      await tester.pumpAndSettle();
      final saved = verify(() => storage.addBookmark(captureAny()))
          .captured
          .single as Bookmark;
      expect(saved.ayah.numberInSurah, 2);

      await tester.tap(find.byTooltip('Larger text'));
      await tester.pumpAndSettle();
      expect(strings[TvFontSize.key], '48.0');
    });

    testWidgets('saves the reading position when leaving', (tester) async {
      await pumpTv(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      TvQuranReader(surah: _surah(2), initialAyahNumber: 4),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.maybePop();
      await tester.pumpAndSettle();

      expect(ints['tv_last_read_surah_v1'], 2);
      expect(ints['tv_last_read_ayah_v1'], 5);
    });
  });

  testWidgets('home and reader lay out right-to-left in Arabic',
      (tester) async {
    ints['tv_last_read_surah_v1'] = 2;
    await pumpTv(tester, const TvHomeScreen(), locale: const Locale('ar'));
    expect(find.text('متابعة القراءة'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(TvQuranReader), findsOneWidget);
    expect(find.byTooltip('تكبير الخط'), findsOneWidget);

    final rail = tester.getCenter(find.byTooltip('تكبير الخط'));
    final verse = tester.getCenter(find.textContaining('آية رقم 1'));
    expect(rail.dx, greaterThan(verse.dx));
  });

  group('DeviceTraits', () {
    const channel = MethodChannel('hafiz_pro/device');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      DeviceTraits.current = const DeviceTraits();
    });

    test('reads TV traits from the Android host', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getDeviceTraits');
        return {
          'isTelevision': true,
          'hasMicrophone': false,
          'hasTouchscreen': false,
        };
      });

      await DeviceTraits.init();

      expect(DeviceTraits.current.isTelevision, isTrue);
      expect(DeviceTraits.current.hasMicrophone, isFalse);
      expect(DeviceTraits.current.hasTouchscreen, isFalse);
    });

    test('keeps the phone layout when the channel is missing', () async {
      await DeviceTraits.init();
      expect(DeviceTraits.current.isTelevision, isFalse);
    });
  });
}
