import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_focus_item.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/juz_ayah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_verse_focus_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_layout_loader.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/services/audio_state.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

/// The verses of a juz, in the layout picked in the reader settings.
class JuzReaderBody extends StatelessWidget {
  const JuzReaderBody({
    super.key,
    required this.juzNumber,
    required this.entries,
    required this.viewModel,
    required this.layout,
    required this.prefs,
    required this.audioUiState,
    required this.progressController,
    required this.onPlayPressed,
    required this.onPlayFrom,
    required this.onChanged,
    this.onPreviousJuz,
    this.onNextJuz,
  });

  final int juzNumber;
  final List<JuzEntry> entries;
  final JuzReaderViewModel viewModel;
  final ReaderAlternateLayoutCoordinator layout;
  final ReadingPreferences prefs;
  final AudioPlayerUiState audioUiState;
  final ReadingProgressController? progressController;
  final void Function(int index) onPlayPressed;

  /// Always plays, even when the verse is already playing.
  final void Function(int index) onPlayFrom;

  /// Called after turning a page or changing a bookmark.
  final VoidCallback onChanged;
  final VoidCallback? onPreviousJuz;
  final VoidCallback? onNextJuz;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = BottomAudioControls.listBottomPadding(audioUiState);
    final previousLabel =
        onPreviousJuz != null ? context.l10n.quranReadPreviousJuz : null;
    final nextLabel = onNextJuz != null ? context.l10n.quranReadNextJuz : null;

    switch (prefs.readerViewMode) {
      case QuranReaderViewMode.mushaf:
        final pageController = layout.mushafPageController;
        if (pageController == null) return const ReaderLayoutLoader();

        final ayahs = entries.whereType<JuzAyah>();
        final slices = buildMushafSlicesForSurah([
          for (final entry in ayahs) entry.ayah,
        ]);
        if (slices.isEmpty) return const SizedBox.shrink();

        return QuranMushafPanel(
          lines: [
            for (final entry in ayahs)
              MushafVerseLine(
                surah: entry.surah,
                ayah: entry.ayah,
                displayArabic: entry.displayArabic,
                playingIndex: entry.index,
              ),
          ],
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
          onPlayFrom: onPlayFrom,
          dark: isDark,
          contentBottomInset: BottomAudioControls.readerBottomClearance(
            context,
            audioUiState,
          ),
          readingProgressController: progressController,
          showSurahBoundaries: true,
          onPreviousNav: onPreviousJuz,
          previousNavLabel: previousLabel,
          onNextNav: onNextJuz,
          nextNavLabel: nextLabel,
        );

      case QuranReaderViewMode.verseFocus:
        final pageController = layout.focusPageController;
        if (pageController == null) return const ReaderLayoutLoader();

        return QuranVerseFocusPanel(
          items: [
            for (final entry in entries.whereType<JuzAyah>())
              VerseFocusItem(
                surah: entry.surah,
                ayah: entry.ayah,
                displayArabic: entry.displayArabic,
                playingIndex: entry.index,
              ),
          ],
          pageController: pageController,
          prefs: prefs,
          onPageChanged: (page) {
            layout.focusPageIndex = page;
            onChanged();
          },
          onControlPressed: onPlayPressed,
          playingIndexNotifier: viewModel.playingIndexNotifier,
          currentBismillah: viewModel.currentBismillahNotifier,
          dark: isDark,
          bottomPadding: bottomPadding,
          readingProgressController: progressController,
          onBookmarkUpdated: onChanged,
          bookmarkViewContext: BookmarkViewContext.juz,
          juzNumber: juzNumber,
          onPreviousNav: onPreviousJuz,
          previousNavLabel: previousLabel,
          onNextNav: onNextJuz,
          nextNavLabel: nextLabel,
        );

      case QuranReaderViewMode.normal:
        return JuzAyahList(
          juzNumber: juzNumber,
          entries: entries,
          viewModel: viewModel,
          prefs: prefs,
          progressController: progressController,
          onPlayPressed: onPlayPressed,
          onBookmarkUpdated: onChanged,
          bottomPadding: bottomPadding,
          onPreviousJuz: onPreviousJuz,
          onNextJuz: onNextJuz,
        );
    }
  }
}
