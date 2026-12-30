import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/bookmark/data/bookmark_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/ayah_card.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bismillah_line.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_adjacent_reader_nav_bar.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_read_detector.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_sheet.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// The verses of a juz as a scrolling list, with a title where a surah starts.
class JuzAyahList extends ConsumerWidget {
  const JuzAyahList({
    super.key,
    required this.juzNumber,
    required this.entries,
    required this.viewModel,
    required this.prefs,
    required this.progressController,
    required this.onPlayPressed,
    required this.onBookmarkUpdated,
    required this.bottomPadding,
    this.onPreviousJuz,
    this.onNextJuz,
  });

  final int juzNumber;
  final List<JuzEntry> entries;
  final JuzReaderViewModel viewModel;
  final ReadingPreferences prefs;
  final ReadingProgressController? progressController;
  final void Function(int index) onPlayPressed;
  final VoidCallback onBookmarkUpdated;
  final double bottomPadding;
  final VoidCallback? onPreviousJuz;
  final VoidCallback? onNextJuz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bookmarks = ref.watch(bookmarkRepositoryProvider);
    final progress = ref.watch(readingProgressRepositoryProvider);
    final reciterId = ref.watch(settingsRepositoryProvider).reciterId;
    final showPlayButton =
        TarteelAudio.reciterForId(reciterId)?.isVerseByVerse ?? true;

    return ScrollablePositionedList.separated(
      padding: EdgeInsets.only(top: 54, bottom: bottomPadding),
      itemCount: entries.length + 1,
      itemScrollController: viewModel.itemScrollController,
      itemPositionsListener: viewModel.itemPositionsListener,
      itemBuilder: (context, index) {
        if (index == entries.length) {
          return QuranAdjacentReaderNavBar(
            onPrevious: onPreviousJuz,
            previousLabel: onPreviousJuz != null
                ? context.l10n.quranReadPreviousJuz
                : null,
            onNext: onNextJuz,
            nextLabel: onNextJuz != null ? context.l10n.quranReadNextJuz : null,
          );
        }

        switch (entries[index]) {
          case JuzSurahTitle(:final title):
            return _SurahMarker(title: title);

          case JuzBismillah(:final verseIndex):
            return Padding(
              key: ValueKey('bismillah_$verseIndex'),
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              child: BismillahLine(
                verseIndex: verseIndex,
                current: viewModel.currentBismillahNotifier,
                style: GoogleFonts.amiri(
                  fontSize: 24,
                  height: 2,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
            );

          case JuzAyah(
              index: final ayahIndex,
              :final surah,
              :final ayah,
              :final displayArabic,
            ):
            final isEven = ayahIndex % 2 == 0;

            return VerseReadDetector(
              controller: progressController,
              index: ayahIndex,
              child: AyahCard(
                key: ValueKey(
                    'ayah_${surah.number}_${ayah.numberInSurah}_${prefs.arabicFontSize}_${prefs.arabicFontFamily}'),
                index: ayahIndex,
                surah: surah,
                ayah: ayah.copyWith(text: displayArabic),
                playingIndexNotifier: viewModel.playingIndexNotifier,
                isPlayingNotifier: viewModel.isPlayingNotifier,
                audioCenter: viewModel.audioCenter,
                loadingMatchJuzNumber: juzNumber,
                prefs: prefs,
                backgroundColor: isDark
                    ? (isEven
                        ? const Color(0xFF101010)
                        : const Color(0xFF0E0E0E))
                    : (isEven
                        ? const Color(0xFFFCFCFC)
                        : const Color(0xFFF2F2F2)),
                showPlayButton: showPlayButton,
                onPlayPressed: onPlayPressed,
                isCompleted: progress.isRead(surah.number, ayah.numberInSurah),
                onMarkAsRead: progressController?.markAsReadUpTo,
                isBookmarked: bookmarks.isBookmarked(surah, ayah),
                onBookmark: (_) async {
                  await bookmarks.toggle(
                    surah: surah,
                    ayah: ayah,
                    viewContext: BookmarkViewContext.juz,
                    juzNumber: juzNumber,
                  );
                  onBookmarkUpdated();
                },
                onShare: () => VerseShareSheet(
                  surah: surah,
                  verse: ayah.numberInSurah,
                  showTranslation: prefs.showTranslation,
                ).openBottomSheet(context),
                verseShareTooltip: context.l10n.verseShareTooltip,
              ),
            );
        }
      },
      separatorBuilder: (_, __) => const SizedBox(height: 2),
    );
  }
}

class _SurahMarker extends StatelessWidget {
  const _SurahMarker({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color:
                    isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
