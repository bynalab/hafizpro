import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/services/audio_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_collapsed.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_bar_expanded.dart';

class BottomAudioControls extends StatelessWidget {
  final AudioPlayerUiState uiState;
  final ValueListenable<int?> playingIndexListenable;
  final String Function(int? index) titleBuilder;

  /// Whether this bottom control bar should currently reflect/drive the shared
  /// global player state.
  final bool isContextActive;

  final Future<void> Function() onTogglePlayPause;

  /// Long-press on the loop button. Loads a chosen verse range and loops it.
  final Future<void> Function()? onRepeatSelectedVerses;

  const BottomAudioControls({
    super.key,
    required this.uiState,
    required this.playingIndexListenable,
    required this.titleBuilder,
    required this.isContextActive,
    required this.onTogglePlayPause,
    this.onRepeatSelectedVerses,
  });

  /// The Mushaf has no play button on each verse, so it always shows a bar to
  /// start the audio from.
  static AudioPlayerUiState stateIn(
    QuranReaderViewMode layout,
    AudioPlayerUiState uiState,
  ) =>
      layout == QuranReaderViewMode.mushaf &&
              uiState == AudioPlayerUiState.hidden
          ? AudioPlayerUiState.collapsed
          : uiState;

  /// Fixed bottom inset for reader UIs when the bar is expanded.
  /// Tune here if [AudioBarExpanded] height changes.
  static const double kReaderBottomInsetExpanded = 200;

  /// Fixed bottom inset for reader UIs when the bar is minimized (collapsed).
  /// Tune here if [AudioBarCollapsed] height changes.
  static const double kReaderBottomInsetMinimized =
      kReaderBottomInsetExpanded - 120;

  /// Space reader bodies should leave above this bar so content is not covered.
  ///
  /// **hidden:** `0` when the bar is absent; only [MediaQuery.viewInsets.bottom]
  /// (IME) is added.
  ///
  /// **collapsed / expanded:** [kReaderBottomInsetMinimized] /
  /// [kReaderBottomInsetExpanded] — no layout math, adjust constants if needed.
  static double readerBottomClearance(
    BuildContext context,
    AudioPlayerUiState uiState,
  ) {
    final ime = MediaQuery.viewInsetsOf(context).bottom;
    switch (uiState) {
      case AudioPlayerUiState.hidden:
        return ime;
      case AudioPlayerUiState.collapsed:
        return kReaderBottomInsetMinimized;
      case AudioPlayerUiState.expanded:
        return kReaderBottomInsetExpanded;
    }
  }

  /// Space under a verse list so the last verse clears the audio bar.
  static double listBottomPadding(AudioPlayerUiState uiState) =>
      switch (uiState) {
        AudioPlayerUiState.hidden => 20,
        AudioPlayerUiState.collapsed => 72,
        AudioPlayerUiState.expanded => 200,
      };

  @override
  Widget build(BuildContext context) {
    if (uiState == AudioPlayerUiState.hidden) {
      return const SizedBox.shrink();
    }

    if (uiState == AudioPlayerUiState.collapsed) {
      return AudioBarCollapsed(
        playingIndexListenable: playingIndexListenable,
        titleBuilder: titleBuilder,
        isContextActive: isContextActive,
        onTogglePlayPause: onTogglePlayPause,
      );
    }

    return AudioBarExpanded(
      playingIndexListenable: playingIndexListenable,
      titleBuilder: titleBuilder,
      isContextActive: isContextActive,
      onTogglePlayPause: onTogglePlayPause,
      onRepeatSelectedVerses: onRepeatSelectedVerses,
    );
  }
}
