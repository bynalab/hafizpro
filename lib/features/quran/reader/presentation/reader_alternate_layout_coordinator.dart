import 'dart:math';

import 'package:flutter/material.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_verses_on_screen.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// Manages page controllers for non-list Quran reader layouts.
///
/// When [QuranReaderViewMode] is [QuranReaderViewMode.verseFocus] or
/// [QuranReaderViewMode.mushaf], the reader uses [PageView]s instead of the
/// scrollable ayah list. This type creates, syncs, and disposes those
/// controllers so [QuranView] and [JuzQuranView] stay aligned.
///
/// Lifecycle: one instance per screen `State`; call [dispose] from
/// `State.dispose`.
class ReaderAlternateLayoutCoordinator {
  /// Controller for verse-focus mode (one item per page).
  ///
  /// Non-null only while verse-focus mode is active.
  PageController? focusPageController;

  /// Controller for mushaf page slices.
  ///
  /// Non-null only while mushaf mode is active.
  PageController? mushafPageController;

  final mushafVersesOnScreen = MushafVersesOnScreen();

  /// Last known page index in verse-focus mode (0-based).
  int focusPageIndex = 0;

  /// Last known slice index in mushaf mode (0-based).
  int mushafPageIndex = 0;

  static const _pageAnimDuration = Duration(milliseconds: 280);

  /// Releases both alternate-layout controllers.
  void dispose() {
    disposeFocus();
    disposeMushaf();
  }

  /// Disposes [focusPageController] and clears verse-focus state.
  void disposeFocus() {
    focusPageController?.dispose();
    focusPageController = null;
  }

  /// Disposes [mushafPageController] and clears mushaf layout state.
  void disposeMushaf() {
    mushafPageController?.dispose();
    mushafPageController = null;
  }

  /// (Re)builds the verse-focus [PageController] at [initialPage].
  ///
  /// [pageCount] is the number of focus pages (surah: ayah count; juz: focus
  /// item count). Replaces any existing focus controller.
  void ensureFocus(int initialPage, int pageCount) {
    if (pageCount <= 0) return;
    final max = pageCount - 1;
    final p = initialPage.clamp(0, max);
    focusPageController?.dispose();
    focusPageController = PageController(initialPage: p);
    focusPageIndex = p;
  }

  /// (Re)builds the mushaf [PageController] at [initialSliceIndex].
  ///
  /// [ayahs] defines mushaf slices (full surah or ordered juz ayahs).
  /// Replaces any existing mushaf controller.
  void ensureMushaf(int initialSliceIndex, List<Ayah> ayahs) {
    final slices = buildMushafSlicesForSurah(ayahs);
    if (slices.isEmpty) return;
    final max = slices.length - 1;
    final p = initialSliceIndex.clamp(0, max);
    mushafPageController?.dispose();
    mushafPageController = PageController(initialPage: p);
    mushafPageIndex = p;
  }

  /// Aligns controllers with the user's [mode] after a layout change or load.
  ///
  /// - **verseFocus:** mushaf torn down; focus controller at [playingIndex]
  ///   or [focusPageIndex], with [focusPageCount] pages.
  /// - **mushaf:** focus torn down; mushaf controller positioned from
  ///   [playingIndex], current [mushafPageIndex], or start of [mushafAyahs].
  /// - **normal:** both alternate controllers disposed (list mode only).
  void syncWithMode({
    required QuranReaderViewMode mode,
    required int? playingIndex,
    required int focusPageCount,
    required List<Ayah> mushafAyahs,
  }) {
    if (focusPageCount <= 0 && mushafAyahs.isEmpty) return;

    if (mode == QuranReaderViewMode.verseFocus) {
      disposeMushaf();
      final idx = playingIndex ?? focusPageIndex;
      ensureFocus(idx, focusPageCount);
      return;
    }

    if (mode == QuranReaderViewMode.mushaf) {
      disposeFocus();
      final slices = buildMushafSlicesForSurah(mushafAyahs);
      if (slices.isEmpty) return;
      final int ayahIdx;
      if (playingIndex != null) {
        ayahIdx = playingIndex.clamp(0, mushafAyahs.length - 1);
      } else if (mushafPageIndex >= 0 && mushafPageIndex < slices.length) {
        ayahIdx = slices[mushafPageIndex].ayahIndices.first;
      } else {
        ayahIdx = 0;
      }
      final sliceIdx = mushafSliceIndexForAyahIndex(slices, ayahIdx);
      ensureMushaf(sliceIdx, mushafAyahs);
      return;
    }

    disposeFocus();
    disposeMushaf();
  }

  /// The verse being read: the top one in the list, the one in focus, or in the
  /// Mushaf the current one if it is on screen, else the top one.
  ///
  /// [verseAtRow] turns a list row into a verse. Null if nothing is shown yet.
  int? verseOnScreen({
    required QuranReaderViewMode mode,
    required int? currentVerse,
    required Iterable<ItemPosition> listPositions,
    required int Function(int row) verseAtRow,
  }) {
    switch (mode) {
      case QuranReaderViewMode.verseFocus:
        return focusPageIndex;

      case QuranReaderViewMode.mushaf:
        final verses = mushafVersesOnScreen.get();
        if (verses.contains(currentVerse)) return currentVerse;
        return verses.isEmpty ? null : verses.reduce(min);

      case QuranReaderViewMode.normal:
        // The list opens at a verse with the end of the one before it still
        // showing in the top tenth.
        final rows = [
          for (final position in listPositions)
            if (position.itemTrailingEdge > 0.1) position.index,
        ];
        return rows.isEmpty ? null : verseAtRow(rows.reduce(min));
    }
  }

  /// Moves the visible page when the audio/list [index] changes.
  ///
  /// For **normal** mode, invokes [onNormalMode] (e.g. scroll the ayah list).
  /// For focus/mushaf, animates the active [PageController] and updates
  /// [focusPageIndex] / [mushafPageIndex], then calls [onLayoutIndicesChanged]
  /// so the host can `setState`.
  ///
  /// [isMounted] guards the post-frame animation retry when the widget tree
  /// is not ready on the first frame.
  void followPlayingIndex({
    required QuranReaderViewMode mode,
    required int index,
    required int focusPageCount,
    required List<Ayah> mushafAyahs,
    required bool Function() isMounted,
    required VoidCallback onLayoutIndicesChanged,
    VoidCallback? onNormalMode,
  }) {
    if (mode == QuranReaderViewMode.normal) {
      onNormalMode?.call();
      return;
    }

    if (mode == QuranReaderViewMode.verseFocus) {
      if (focusPageCount <= 0) return;
      final p = index.clamp(0, focusPageCount - 1);
      _animateFocusPage(p, isMounted);
      focusPageIndex = p;
      onLayoutIndicesChanged();
      return;
    }

    if (mode == QuranReaderViewMode.mushaf) {
      if (mushafAyahs.isEmpty) return;
      final slices = buildMushafSlicesForSurah(mushafAyahs);
      if (slices.isEmpty) return;
      final p = mushafSliceIndexForAyahIndex(
        slices,
        index.clamp(0, mushafAyahs.length - 1),
      );
      _animateMushafPage(p, isMounted);
      mushafPageIndex = p;
      onLayoutIndicesChanged();
    }
  }

  /// Animates verse-focus [PageView] to [page], with a post-frame retry if
  /// the controller is not attached yet.
  void _animateFocusPage(int page, bool Function() isMounted) {
    void animate() {
      final c = focusPageController;
      if (c != null && c.hasClients) {
        c.animateToPage(
          page,
          duration: _pageAnimDuration,
          curve: Curves.easeOutCubic,
        );
      }
    }

    animate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isMounted()) return;
      animate();
    });
  }

  /// Animates mushaf [PageView] to [page], with a post-frame retry if the
  /// controller is not attached yet.
  void _animateMushafPage(int page, bool Function() isMounted) {
    void animate() {
      final c = mushafPageController;
      // Moving to the page that is already open closes the menu on selected
      // words.
      if (c != null && c.hasClients && c.page != page) {
        c.animateToPage(
          page,
          duration: _pageAnimDuration,
          curve: Curves.easeOutCubic,
        );
      }
    }

    animate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isMounted()) return;
      animate();
    });
  }
}
