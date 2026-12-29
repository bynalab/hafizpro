import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_focus_item.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_verse_focus_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_layout_loader.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

/// The verses of a surah, in the layout picked in the reader settings.
class SurahReaderBody extends StatelessWidget {
  const SurahReaderBody({
    super.key,
    required this.surah,
    required this.viewModel,
    required this.layout,
    required this.prefs,
    required this.audioUiState,
    required this.progressController,
    required this.onChanged,
    this.onPreviousSurah,
    this.onNextSurah,
  });

  final Surah surah;
  final QuranViewModel viewModel;
  final ReaderAlternateLayoutCoordinator layout;
  final ReadingPreferences prefs;
  final AudioPlayerUiState audioUiState;
  final ReadingProgressController? progressController;

  /// Called after turning a page or changing a bookmark.
  final VoidCallback onChanged;
  final VoidCallback? onPreviousSurah;
  final VoidCallback? onNextSurah;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showBismillah = viewModel.shouldShowBismillah(surah.number);
    final bottomPadding = BottomAudioControls.listBottomPadding(audioUiState);
    final previousLabel =
        onPreviousSurah != null ? context.l10n.quranReadPreviousSurah : null;
    final nextLabel =
        onNextSurah != null ? context.l10n.quranReadNextSurah : null;

    switch (prefs.readerViewMode) {
      case QuranReaderViewMode.mushaf:
        final pageController = layout.mushafPageController;
        if (pageController == null) return const ReaderLayoutLoader();

        final slices = buildMushafSlicesForSurah(surah.ayahs);
        if (slices.isEmpty) return const SizedBox.shrink();

        return QuranMushafPanel(
          lines: mushafLinesForSurah(surah, showBismillah: showBismillah),
          slices: slices,
          versesOnScreen: layout.mushafVersesOnScreen,
          pageController: pageController,
          prefs: prefs,
          onPageChanged: (page) {
            layout.mushafPageIndex = page;
            onChanged();
          },
          playingIndexNotifier: viewModel.playingIndexNotifier,
          currentBismillah: viewModel.currentBismillahNotifier,
          dark: isDark,
          contentBottomInset: BottomAudioControls.readerBottomClearance(
            context,
            audioUiState,
          ),
          readingProgressController: progressController,
          onPreviousNav: onPreviousSurah,
          previousNavLabel: previousLabel,
          onNextNav: onNextSurah,
          nextNavLabel: nextLabel,
        );

      case QuranReaderViewMode.verseFocus:
        final pageController = layout.focusPageController;
        if (pageController == null) return const ReaderLayoutLoader();

        return QuranVerseFocusPanel(
          items: verseFocusItemsForSurah(surah, showBismillah: showBismillah),
          pageController: pageController,
          prefs: prefs,
          onPageChanged: (page) {
            layout.focusPageIndex = page;
            onChanged();
          },
          onControlPressed: viewModel.onAyahControlPressed,
          playingIndexNotifier: viewModel.playingIndexNotifier,
          currentBismillah: viewModel.currentBismillahNotifier,
          isPlayingNotifier: viewModel.isPlayingNotifier,
          audioCenter: viewModel.audioCenter,
          dark: isDark,
          bottomPadding: bottomPadding,
          readingProgressController: progressController,
          onBookmarkUpdated: onChanged,
          loadingMatchSurahNumber: surah.number,
          onPreviousNav: onPreviousSurah,
          previousNavLabel: previousLabel,
          onNextNav: onNextSurah,
          nextNavLabel: nextLabel,
        );

      case QuranReaderViewMode.normal:
        return QuranAyahList(
          surah: surah,
          showBismillah: showBismillah,
          playingIndexNotifier: viewModel.playingIndexNotifier,
          currentBismillah: viewModel.currentBismillahNotifier,
          isPlayingNotifier: viewModel.isPlayingNotifier,
          audioCenter: viewModel.audioCenter,
          scrollController: viewModel.itemScrollController,
          itemPositionsListener: viewModel.itemPositionsListener,
          onControlPressed: viewModel.onAyahControlPressed,
          onBookmarkUpdated: onChanged,
          readingProgressController: progressController,
          bottomPadding: bottomPadding,
          onPreviousSurah: onPreviousSurah,
          onNextSurah: onNextSurah,
        );
    }
  }
}
