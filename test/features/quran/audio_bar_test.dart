import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_collapsed.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_expanded.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:just_audio/just_audio.dart';
import 'package:mocktail/mocktail.dart';

class MockAudioCenter extends Mock implements AudioCenter {}

class MockAudioPlayer extends Mock implements AudioPlayer {}

void main() {
  late MockAudioCenter center;
  late MockAudioPlayer player;
  late ValueNotifier<int?> playingIndex;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    center = MockAudioCenter();
    player = MockAudioPlayer();
    playingIndex = ValueNotifier(null);
    addTearDown(playingIndex.dispose);

    when(() => center.audioPlayer).thenReturn(player);
    when(() => center.isLoading).thenReturn(false);
    when(() => center.repeatingAyahRange).thenReturn(null);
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
  });

  Future<void> pumpBar(WidgetTester tester, Widget bar) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: bar),
      ),
    );
    await tester.pump();
  }

  AudioBarExpanded expandedBar({
    bool isContextActive = true,
    double speed = 1,
    ValueChanged<double>? onSpeed,
    VoidCallback? onToggle,
  }) {
    return AudioBarExpanded(
      audioCenter: center,
      playingIndexListenable: playingIndex,
      titleBuilder: (index) => 'Verse ${index ?? '-'}',
      isContextActive: isContextActive,
      speed: speed,
      onSpeedChanged: (next) async => onSpeed?.call(next),
      onTogglePlayPause: () async => onToggle?.call(),
      onRepeatSelectedVerses: null,
    );
  }

  testWidgets('expanded bar plays, skips and changes speed', (tester) async {
    var toggles = 0;
    final speeds = <double>[];
    await pumpBar(
      tester,
      expandedBar(onToggle: () => toggles++, onSpeed: speeds.add),
    );

    await tester.tap(find.byIcon(Icons.pause));
    await tester.tap(find.text('1.0x'));
    await tester.tap(find.byType(IconButton).at(2));

    expect(toggles, 1);
    expect(speeds, [1.5]);
    verify(() => player.seekToNext()).called(1);
  });

  testWidgets('speed goes back to 1x after 2x', (tester) async {
    final speeds = <double>[];
    await pumpBar(tester, expandedBar(speed: 2, onSpeed: speeds.add));

    await tester.tap(find.text('2.0x'));

    expect(speeds, [1.0]);
  });

  testWidgets('expanded bar ignores audio from another surah', (tester) async {
    await pumpBar(tester, expandedBar(isContextActive: false));

    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await tester.tap(find.byType(IconButton).at(2));

    verifyNever(() => player.seekToNext());
  });

  testWidgets('shows the verse range being repeated', (tester) async {
    when(() => center.repeatingAyahRange).thenReturn((start: 3, end: 7));
    await pumpBar(tester, expandedBar());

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
    await pumpBar(
      tester,
      AudioBarCollapsed(
        audioCenter: center,
        playingIndexListenable: playingIndex,
        titleBuilder: (_) => 'Al-Faatiha',
        isContextActive: true,
        onTogglePlayPause: () async => toggles++,
      ),
    );

    await tester.tap(find.byIcon(Icons.pause_rounded));
    expect(toggles, 1);
    verifyNever(() => center.setUiState(AudioPlayerUiState.expanded));

    await tester.tap(find.text('Al-Faatiha'));
    verify(() => center.setUiState(AudioPlayerUiState.expanded)).called(1);
  });
}
