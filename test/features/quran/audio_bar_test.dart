import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/services/audio_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_collapsed.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_expanded.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  late MockAudioPlayer player;
  late ValueNotifier<int?> playingIndex;
  late StreamController<double> speeds;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    player = MockAudioPlayer();
    playingIndex = ValueNotifier(null);
    addTearDown(playingIndex.dispose);
    speeds = StreamController.broadcast();
    addTearDown(speeds.close);

    when(() => player.positionStream).thenAnswer((_) => const Stream.empty());
    when(() => player.sequenceStateStream)
        .thenAnswer((_) => const Stream.empty());
    when(() => player.playerStateStream).thenAnswer(
      (_) => Stream.value(PlayerState(true, ProcessingState.ready)),
    );
    when(() => player.loopModeStream)
        .thenAnswer((_) => Stream.value(LoopMode.all));
    when(() => player.duration).thenReturn(const Duration(minutes: 1));
    when(() => player.hasPrevious).thenReturn(false);
    when(() => player.hasNext).thenReturn(true);
    when(() => player.seekToNext()).thenAnswer((_) async {});
    when(() => player.speed).thenReturn(1);
    when(() => player.speedStream).thenAnswer((_) => speeds.stream);
    when(() => player.setSpeed(any())).thenAnswer((call) async {
      speeds.add(call.positionalArguments.first as double);
    });
  });

  Future<AudioCenter> pumpBar(
    WidgetTester tester,
    Widget bar, {
    AudioState audio = const AudioState(),
  }) async {
    final center = FakeAudioCenter(initial: audio, player: player);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [audioCenterProvider.overrideWith(() => center)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: bar),
        ),
      ),
    );
    await tester.pump();
    return center;
  }

  AudioBarExpanded expandedBar({
    bool isContextActive = true,
    VoidCallback? onToggle,
  }) {
    return AudioBarExpanded(
      playingIndexListenable: playingIndex,
      titleBuilder: (index) => 'Verse ${index ?? '-'}',
      isContextActive: isContextActive,
      onTogglePlayPause: () async => onToggle?.call(),
      onRepeatSelectedVerses: null,
    );
  }

  testWidgets('expanded bar plays, skips and changes speed', (tester) async {
    var toggles = 0;
    await pumpBar(tester, expandedBar(onToggle: () => toggles++));

    await tester.tap(find.byIcon(Icons.pause));
    await tester.tap(find.text('1.0x'));
    await tester.tap(find.byType(IconButton).at(2));

    expect(toggles, 1);
    verify(() => player.setSpeed(1.5)).called(1);
    verify(() => player.seekToNext()).called(1);
    await tester.pump();
    expect(find.text('1.5x'), findsOneWidget);
  });

  testWidgets('shows a loader while audio waits, and can still be paused',
      (tester) async {
    var toggles = 0;
    await pumpBar(
      tester,
      expandedBar(onToggle: () => toggles++),
      audio: const AudioState(isStalled: true),
    );

    expect(find.byIcon(Icons.pause), findsNothing);
    await tester.tap(find.byType(CircularProgressIndicator));
    expect(toggles, 1);
  });

  // 2.5x can only come from the test screen, which shares the player.
  for (final (speed, label) in [(2.0, '2.0x'), (2.5, '2.5x')]) {
    testWidgets('opens at the player speed $label, then goes back to 1x',
        (tester) async {
      when(() => player.speed).thenReturn(speed);
      await pumpBar(tester, expandedBar());

      await tester.tap(find.text(label));

      verify(() => player.setSpeed(1)).called(1);
    });
  }

  testWidgets('expanded bar ignores audio from another surah', (tester) async {
    await pumpBar(tester, expandedBar(isContextActive: false));

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.byType(IconButton).at(2));

    verifyNever(() => player.seekToNext());
  });

  testWidgets('shows the verse range being repeated', (tester) async {
    await pumpBar(
      tester,
      expandedBar(),
      audio: const AudioState(repeatRange: (start: 3, end: 7)),
    );

    expect(find.text('3-7'), findsOneWidget);
  });

  testWidgets('title follows the playing verse', (tester) async {
    await pumpBar(tester, expandedBar());

    playingIndex.value = 4;
    await tester.pump();

    expect(find.text('Verse 4'), findsOneWidget);
  });

  testWidgets('collapsed bar plays, and expands when tapped', (tester) async {
    var toggles = 0;
    final center = await pumpBar(
      tester,
      AudioBarCollapsed(
        playingIndexListenable: playingIndex,
        titleBuilder: (_) => 'Al-Faatiha',
        isContextActive: true,
        onTogglePlayPause: () async => toggles++,
      ),
    );

    await tester.tap(find.byIcon(Icons.pause_rounded));
    expect(toggles, 1);
    expect(center.current.uiState, AudioPlayerUiState.hidden);

    await tester.tap(find.text('Al-Faatiha'));
    expect(center.current.uiState, AudioPlayerUiState.expanded);
  });
}
