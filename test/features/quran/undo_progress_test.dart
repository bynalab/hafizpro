import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/screens/quran_reader_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/shared_prefs_storage_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

/// Stands in for home, which shows progress and is under the reader.
class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Text(
          'read ${ref.watch(readingProgressRepositoryProvider).totalRead}',
        ),
      );
}

void main() {
  final getIt = GetIt.instance;
  late IStorageService storage;
  late MockQuranRepository quran;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = SharedPrefsStorageService(await SharedPreferences.getInstance());
    await storage.setProgressTrackingMode('manual');

    quran = MockQuranRepository();
    when(() => quran.getSurah(any())).thenAnswer(
      (_) async => findSurahByNumber(1).copyWith(
        ayahs: [
          for (var i = 1; i <= 7; i++) Ayah(numberInSurah: i, text: 'verse $i'),
        ],
      ),
    );
    final audioPlayer = AudioPlayer();
    addTearDown(audioPlayer.dispose);
    final audio = MockAudioServices();
    when(() => audio.audioPlayer).thenReturn(audioPlayer);
    getIt
      ..registerSingleton<IStorageService>(storage)
      ..registerSingleton<AudioServices>(audio);
  });

  tearDown(getIt.reset);

  testWidgets('undo works after the reader has closed', (tester) async {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;

    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [quranRepositoryProvider.overrideWithValue(quran)],
        child: MaterialApp(
          navigatorKey: navigator,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const _Home(),
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => QuranView(surah: findSurahByNumber(1)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byIcon(Icons.done_all).at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(storage.getReadAyahs(1), {1, 2});

    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(QuranView), findsNothing);

    await tester.tap(find.text('Undo'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(storage.getReadAyahs(1), isEmpty);
    expect(find.text('read 0'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });
}
