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

void main() {
  late MockIStorageService storage;
  late StreamController<PlayerState> playerStates;

  setUpAll(() {
    registerFallbackValue(Surah());
    registerFallbackValue(Ayah());
  });

  setUp(() {
    setupTestLocator();
    final getIt = GetIt.instance;
    getIt.registerSingleton<RecitationVerificationService>(
      RecitationVerificationService(),
    );

    storage = getIt<IStorageService>() as MockIStorageService;
    when(() => storage.checkAutoPlay()).thenReturn(false);
    when(() => storage.saveLastRead(any(), any()))
        .thenAnswer((_) async => true);
    when(() => storage.setInt(any(), any())).thenAnswer((_) async => true);

    playerStates = StreamController<PlayerState>();
    final player = MockAudioPlayer();
    when(() => player.playerStateStream).thenAnswer((_) => playerStates.stream);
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
}
