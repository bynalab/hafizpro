import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/recitation_verification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

class MockRecitationService extends Mock
    implements RecitationVerificationService {}

void main() {
  late MockIStorageService storage;
  late StreamController<PlayerState> playerStates;
  late MockRecitationService speech;

  setUpAll(() {
    registerFallbackValue(Surah());
    registerFallbackValue(Ayah());
  });

  setUp(() {
    setupTestLocator();
    final getIt = GetIt.instance;
    speech = MockRecitationService();
    when(speech.stopListening).thenAnswer((_) async {});
    getIt.registerSingleton<RecitationVerificationService>(speech);

    storage = getIt<IStorageService>() as MockIStorageService;
    when(() => storage.checkAutoPlay()).thenReturn(false);
    when(() => storage.saveLastRead(any(), any()))
        .thenAnswer((_) async => true);
    when(() => storage.setInt(any(), any())).thenAnswer((_) async => true);

    playerStates = StreamController<PlayerState>();
    final player = MockAudioPlayer();
    when(() => player.playerStateStream).thenAnswer((_) => playerStates.stream);
    when(() => player.playing).thenReturn(false);
    when(() => player.positionStream).thenAnswer((_) => const Stream.empty());

    final audio = getIt<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(player);
    when(() => audio.setLoopMode(LoopMode.off)).thenAnswer((_) async {});
    when(() => audio.stop(trackEvent: any(named: 'trackEvent')))
        .thenAnswer((_) async {});
  });

  tearDown(() async {
    await playerStates.close();
    tearDownTestLocator();
  });

  Future<void> show(WidgetTester tester, TestScreen screen) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: screen),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Only a finished test verse is saved as the last test',
      (tester) async {
    final finished = PlayerState(false, ProcessingState.completed);

    // What the player says first when something else finished before the test.
    playerStates.add(finished);
    await show(
      tester,
      TestScreen(surah: Surah(), currentAyah: Ayah(), isLoading: true),
    );
    verifyNever(() => storage.saveLastRead(any(), any()));

    final surah = findSurahByNumber(2);
    final verse = Ayah(number: 12, numberInSurah: 5);
    await show(tester, TestScreen(surah: surah, currentAyah: verse));
    playerStates.add(finished);
    await tester.pump();
    verify(() => storage.saveLastRead(surah, verse)).called(1);
  });

  group('Guess the next Ayah', () {
    final guess = find.text('Guess the next Ayah');
    final surah = findSurahByNumber(112).copyWith(
      ayahs: [
        for (var number = 1; number <= 4; number++)
          Ayah(number: 6221 + number, numberInSurah: number, text: 'text'),
      ],
    );

    Future<void> tapGuess(WidgetTester tester) async {
      await tester.ensureVisible(guess);
      await tester.tap(guess);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('says so when the microphone is refused', (tester) async {
      when(() => speech.startListening(any()))
          .thenAnswer((_) async => ListenStart.notAllowed);
      await show(
        tester,
        TestScreen(surah: surah, currentAyah: surah.ayahs.first),
      );
      await tapGuess(tester);

      expect(find.textContaining('Allow the microphone'), findsOneWidget);
      expect(guess, findsOneWidget);
    });

    testWidgets('says so when nothing was heard, and stops when leaving',
        (tester) async {
      when(() => speech.startListening(any()))
          .thenAnswer((_) async => ListenStart.listening);
      await show(
        tester,
        TestScreen(surah: surah, currentAyah: surah.ayahs.first),
      );
      await tapGuess(tester);
      await tester.tap(find.byIcon(Icons.stop_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining("didn't hear anything"), findsOneWidget);

      clearInteractions(speech);
      await tester.pumpWidget(const SizedBox());
      verify(speech.stopListening).called(1);
    });

    Future<void> recite(WidgetTester tester, RecitationResultType type) async {
      when(() => speech.startListening(any())).thenAnswer((call) async {
        (call.positionalArguments.first as void Function(String))('heard');
        return ListenStart.listening;
      });
      when(() => speech.verify(any(), any())).thenAnswer(
        (call) => RecitationResult(
          expectedText: 'the real verse',
          recognizedText: 'heard',
          similarity: 0.5,
          type: type,
        ),
      );
      await show(
        tester,
        TestScreen(surah: surah, currentAyah: surah.ayahs.first),
      );
      await tapGuess(tester);
      await tester.tap(find.byIcon(Icons.stop_rounded));
      await tester.pump();
      await tester.pumpAndSettle();
    }

    testWidgets('shows the verse when it sounds right, then continues from it',
        (tester) async {
      await recite(tester, RecitationResultType.correct);
      expect(find.text('the real verse'), findsOneWidget);
      expect(find.text('Verse 1'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Verse 2'), findsOneWidget);
      expect(find.text('the real verse'), findsNothing);
      expect(guess, findsOneWidget);
    });

    testWidgets('hides the verse when it did not match, until asked',
        (tester) async {
      await recite(tester, RecitationResultType.incorrect);
      expect(find.text('the real verse'), findsNothing);
      expect(find.text('Continue'), findsNothing);
      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Show verse'));
      await tester.pumpAndSettle();
      expect(find.text('the real verse'), findsOneWidget);
      expect(find.text('Continue').hitTestable(), findsOneWidget);
    });

    testWidgets('does not listen on the last verse', (tester) async {
      await show(
        tester,
        TestScreen(surah: surah, currentAyah: surah.ayahs.last),
      );
      await tapGuess(tester);

      expect(find.text('No next verse in this surah'), findsOneWidget);
      verifyNever(() => speech.startListening(any()));
    });
  });
}
