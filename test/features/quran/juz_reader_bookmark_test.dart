import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/juz_reader_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

class MockAudioServices extends Mock implements AudioServices {}

void main() {
  final getIt = GetIt.instance;
  late IStorageService storage;
  late MockQuranRepository quran;

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  setUp(() async {
    await getIt.reset();
    SharedPreferences.setMockInitialValues({});
    storage = SharedPrefsStorageService(await SharedPreferences.getInstance());

    // Like the web API, these verses don't say which surah they belong to.
    quran = MockQuranRepository();
    when(() => quran.getSurahs(any())).thenAnswer((call) async {
      final numbers = call.positionalArguments.first as List<int>;
      return [
        for (final surah in numbers.map(findSurahByNumber))
          surah.copyWith(
            ayahs: [
              for (var i = 1; i <= surah.numberOfAyahs; i++)
                Ayah(numberInSurah: i, text: 'verse $i'),
            ],
          ),
      ];
    });

    final audioPlayer = AudioPlayer();
    addTearDown(audioPlayer.dispose);
    final audio = MockAudioServices();
    when(() => audio.audioPlayer).thenReturn(audioPlayer);

    getIt
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioServices>(audio);
  });

  tearDown(getIt.reset);

  testWidgets('a verse can be bookmarked and un-bookmarked from a juz',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: JuzQuranView(juz: findJuzByNumber(30)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.bookmark_rounded), findsNothing);

    await tester.tap(find.byIcon(Icons.bookmark_outline_rounded).first);
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
    expect(storage.getBookmarks().single.surah.number, 78);
    expect(storage.getBookmarks().single.juzNumber, 30);

    await tester.tap(find.byIcon(Icons.bookmark_rounded));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.bookmark_rounded), findsNothing);
    expect(storage.getBookmarks(), isEmpty);
  });
}
