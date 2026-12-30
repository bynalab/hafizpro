import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/bookmark/data/bookmark_repository.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/ayah_card.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bismillah_line.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_adjacent_reader_nav_bar.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_sheet.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:hafiz_test/shared/widgets/metrics_scrollbar.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class QuranAyahList extends ConsumerWidget {
  final Surah surah;
  final bool showBismillah;
  final ValueNotifier<int?> playingIndexNotifier;
  final ValueListenable<int?> currentBismillah;
  final ValueNotifier<bool> isPlayingNotifier;
  final ItemScrollController scrollController;
  final ItemPositionsListener itemPositionsListener;
  final void Function(int index) onControlPressed;
  final VoidCallback? onProgressUpdated;
  final VoidCallback? onBookmarkUpdated;
  final int? juzNumber;
  final ReadingProgressController? readingProgressController;
  final double bottomPadding;
  final VoidCallback? onPreviousSurah;
  final VoidCallback? onNextSurah;
  final AudioCenter audioCenter;

  const QuranAyahList({
    super.key,
    required this.surah,
    required this.showBismillah,
    required this.playingIndexNotifier,
    required this.currentBismillah,
    required this.isPlayingNotifier,
    required this.audioCenter,
    required this.scrollController,
    required this.itemPositionsListener,
    required this.onControlPressed,
    this.onProgressUpdated,
    this.onBookmarkUpdated,
    this.juzNumber,
    this.readingProgressController,
    this.bottomPadding = 30,
    this.onPreviousSurah,
    this.onNextSurah,
  });

  int get _offset => showBismillah ? 1 : 0;

  int get _footerListIndex => surah.ayahs.length + _offset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final storage = getIt<IStorageService>();
    final bookmarks = ref.watch(bookmarkRepositoryProvider);
    final progress = ref.watch(readingProgressRepositoryProvider);
    final prefs = ReadingPreferences.fromStorage(storage);

    final reciterId = ref.watch(settingsRepositoryProvider).reciterId;
    final reciter = TarteelAudio.reciterForId(reciterId);
    final showPlayButton = reciter?.isVerseByVerse ?? true;

    return MetricsScrollbar(
      child: ScrollablePositionedList.separated(
        padding: EdgeInsets.only(top: 30, bottom: bottomPadding),
        itemCount: surah.ayahs.length + _offset + 1,
        itemScrollController: scrollController,
        itemPositionsListener: itemPositionsListener,
        itemBuilder: (_, index) {
          if (index == _footerListIndex) {
            return KeyedSubtree(
              key: const ValueKey('surah_end_nav'),
              child: QuranAdjacentReaderNavBar(
                onPrevious: onPreviousSurah,
                previousLabel: onPreviousSurah != null
                    ? context.l10n.quranReadPreviousSurah
                    : null,
                onNext: onNextSurah,
                nextLabel: onNextSurah != null
                    ? context.l10n.quranReadNextSurah
                    : null,
              ),
            );
          }

          if (showBismillah && index == 0) {
            return Padding(
              key: const ValueKey('bismillah'),
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              child: BismillahLine(
                verseIndex: 0,
                current: currentBismillah,
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  height: 2,
                  color: isDark ? Colors.white : AppColors.black500,
                ),
              ),
            );
          }

          final ayahIndex = index - _offset;
          final isEven = ayahIndex % 2 == 0;

          final ayah = surah.ayahs[ayahIndex];
          final displayText = (showBismillah && ayahIndex == 0)
              ? Bismillah.trimLeadingForDisplay(ayah.text)
              : ayah.text;

          final isCompleted = progress.isRead(surah.number, ayah.numberInSurah);

          return VisibilityDetector(
            key: ValueKey('ayah_vis_${ayah.numberInSurah}'),
            onVisibilityChanged: (info) {
              readingProgressController?.onVerseVisibilityChanged(
                ayahIndex,
                info.visibleFraction,
              );
            },
            child: AyahCard(
              key: ValueKey(
                  'ayah_${ayah.numberInSurah}_${prefs.arabicFontSize}_${prefs.arabicFontFamily}'),
              index: index - _offset,
              surah: surah,
              ayah: ayah.copyWith(text: displayText),
              playingIndexNotifier: playingIndexNotifier,
              isPlayingNotifier: isPlayingNotifier,
              audioCenter: audioCenter,
              loadingMatchSurahNumber: surah.number,
              prefs: prefs,
              isCompleted: isCompleted,
              backgroundColor: isDark
                  ? (isEven ? const Color(0xFF101010) : const Color(0xFF0E0E0E))
                  : (isEven ? AppColors.gray500 : AppColors.gray50),
              showPlayButton: showPlayButton,
              onPlayPressed: (_) => onControlPressed(ayahIndex),
              onMarkAsRead: readingProgressController?.markAsReadUpTo,
              isBookmarked: bookmarks.isBookmarked(surah, ayah),
              onBookmark: (_) async {
                await bookmarks.toggle(
                  surah: surah,
                  ayah: ayah,
                  viewContext: BookmarkViewContext.surah,
                );
                onBookmarkUpdated?.call();
              },
              onShare: () => VerseShareSheet(
                surah: surah,
                verse: ayah.numberInSurah,
                showTranslation: prefs.showTranslation,
              ).openBottomSheet(context),
              verseShareTooltip: context.l10n.verseShareTooltip,
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(height: 2),
      ),
    );
  }
}
