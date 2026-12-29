import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_dashboard_search.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/reading_place_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/bookmark/data/bookmark_repository.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
// import 'package:hafiz_test/features/quran/lists/presentation/screens/surah_list_screen.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/home/presentation/widgets/dashboard_feature_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/search_field.dart';
import 'package:hafiz_test/features/home/presentation/widgets/segmented_switch.dart';
import 'package:hafiz_test/shared/widgets/circle_icon_button.dart';
import 'package:hafiz_test/shared/widgets/juz_card.dart';
import 'package:hafiz_test/shared/widgets/surah_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/continue_last_test_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/continue_reading_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/now_playing_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/quran_progress_card.dart';
// import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_card.dart';

class QuranDashboardPage extends ConsumerStatefulWidget {
  const QuranDashboardPage({
    super.key,
    required this.segmentIndex,
    required this.onSegmentChanged,
    required this.searchController,
    required this.query,
    required this.onOpenSettings,
    required this.onToggleTheme,
  });

  final int segmentIndex;
  final ValueChanged<int> onSegmentChanged;
  final TextEditingController searchController;
  final String query;
  final VoidCallback onOpenSettings;
  final VoidCallback onToggleTheme;

  @override
  ConsumerState<QuranDashboardPage> createState() => _QuranDashboardPageState();
}

class _QuranDashboardPageState extends ConsumerState<QuranDashboardPage>
    with AutoRouteAwareStateMixin<QuranDashboardPage> {
  bool get _isSearching => widget.query.trim().isNotEmpty;

  /// Bookmarks, progress and last read may have changed on the screen just closed.
  @override
  void didPopNext() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final audioCenter = ref.watch(audioCenterProvider);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    const pillOuterBottomPadding = 18.0;
    const pillHeight = 44.0;
    const pillVerticalPadding = 8.0;
    const bottomNavReserved =
        pillOuterBottomPadding + pillHeight + (pillVerticalPadding * 2);

    final surahSearch = resolveSurahDashboardSearch(widget.query);
    final displaySurahs =
        widget.segmentIndex == 0 ? surahSearch.surahs : surahList;
    final displayJuz = _isSearching ? searchJuz(widget.query) : juzList;

    final lastRead = getIt<IStorageService>().getLastRead();
    final progress = ref.watch(readingProgressRepositoryProvider);
    final newestBookmark =
        ref.watch(bookmarkRepositoryProvider).getAll().firstOrNull;
    // Until a reader has saved a place, start from the newest bookmark.
    final place = ref.watch(readingPlaceRepositoryProvider).get() ??
        (newestBookmark == null
            ? null
            : ReadingPlace.fromBookmark(newestBookmark));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Row(
                  children: [
                    CircleIconButton(
                      background: AppColors.green500,
                      icon: SvgPicture.asset(
                        'assets/img/quran-01.svg',
                        width: 20,
                        height: 20,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      onTap: () {},
                    ),
                    const Spacer(),
                    CircleIconButton(
                      background: DashboardPalette.iconButtonBg(context),
                      icon: Icon(
                        Theme.of(context).brightness == Brightness.dark
                            ? Icons.light_mode
                            : Icons.dark_mode,
                        color: DashboardPalette.primaryText(context),
                      ),
                      onTap: widget.onToggleTheme,
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      background: DashboardPalette.iconButtonBg(context),
                      icon: const Icon(
                        Icons.settings,
                        color: null,
                      ),
                      onTap: widget.onOpenSettings,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SearchField(
                  controller: widget.searchController,
                  hintText: widget.segmentIndex == 0
                      ? context.l10n.searchBySurahOrVerseHint
                      : context.l10n.searchByJuzHint,
                ),
                const SizedBox(height: 10),
                if (!_isSearching) ...[
                  if (progress.isTracking) ...[
                    QuranProgressCard(
                      percentage: progress.completion,
                      totalRead: progress.totalRead,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (lastRead == null)
                    DashboardFeatureCard(
                      background: DashboardPalette.cardTeal(context),
                      title: context.l10n.dashboardChallengeTitle,
                      onTap: () {
                        AnalyticsService.trackButtonClick('Challenge Yourself',
                            screen: 'Main Menu');
                        context.pushRoute(TestBySurahRoute());
                      },
                      right: Image.asset(
                        'assets/img/quran_question_icon.png',
                        width: 56,
                        height: 56,
                        fit: BoxFit.contain,
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                            'assets/img/brain.svg',
                            width: 18,
                            height: 18,
                            colorFilter: ColorFilter.mode(
                              DashboardPalette.primaryText(context),
                              BlendMode.srcIn,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              context.l10n.dashboardChallengeDescription,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: DashboardPalette.primaryText(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: DashboardPalette.primaryText(context),
                          ),
                        ],
                      ),
                    )
                  else
                    ContinueLastTestCard(lastRead: lastRead),
                  if (place != null) ...[
                    const SizedBox(height: 10),
                    ContinueReadingCard(place: place),
                  ],
                  // const SizedBox(height: 10),
                  // const TakbeerCard(),
                  Builder(
                    builder: (context) {
                      final currentSurahNumber = audioCenter.currentSurahNumber;
                      final currentSurahName = audioCenter.currentSurahName;
                      final currentJuzNumber = audioCenter.currentJuzNumber;

                      if (currentJuzNumber == null &&
                          (currentSurahNumber == null ||
                              currentSurahName == null)) {
                        return const SizedBox.shrink();
                      }

                      final title = currentJuzNumber != null
                          ? context.l10n.juzNumberLabel(currentJuzNumber)
                          : (currentSurahName ?? '');

                      return Column(
                        children: [
                          const SizedBox(height: 10),
                          NowPlayingCard(
                            audioPlayer: audioCenter.audioPlayer,
                            title: title,
                            isLoading: audioCenter.isLoading,
                            onTap: () {
                              final juzNumber = currentJuzNumber;
                              if (juzNumber != null) {
                                final juz = findJuzByNumber(juzNumber);
                                context.pushJuzReader(juz);
                                return;
                              }

                              final surahNumber = currentSurahNumber;
                              final surahName = currentSurahName;
                              if (surahNumber == null || surahName == null) {
                                return;
                              }

                              final surah = Surah(
                                number: surahNumber,
                                englishName: surahName,
                              );

                              AnalyticsService.trackSurahSelected(
                                surah.englishName,
                                surah.number,
                              );

                              context.pushSurahReader(surah);
                            },
                          ),
                          const SizedBox(height: 14),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.dashboardListenReadHeader,
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: DashboardPalette.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          if (!_isSearching)
            SliverPersistentHeader(
              pinned: true,
              delegate: _PinnedSegmentHeaderDelegate(
                minExtent: 58,
                maxExtent: 58,
                child: Container(
                  color: DashboardPalette.pinnedHeaderBg(context),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SegmentedSwitch(
                    leftLabel: context.l10n.segmentSurah,
                    rightLabel: context.l10n.segmentJuz,
                    index: widget.segmentIndex,
                    onChanged: widget.onSegmentChanged,
                  ),
                ),
              ),
            )
          else
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
          if (widget.segmentIndex == 0)
            SliverList.separated(
              itemCount: displaySurahs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final surah = displaySurahs[i];

                return SurahCard(
                  surah: surah,
                  onTap: () {
                    AnalyticsService.trackSurahSelected(
                      surah.englishName,
                      surah.number,
                    );

                    context.pushSurahReader(
                      surah,
                      initialAyahNumber: surahSearch.initialAyahNumber,
                    );
                  },
                  onPlay: () async {
                    await audioCenter.toggleSurah(surah);
                  },
                  isPlaying: audioCenter.isCurrentSurah(surah.number) &&
                      audioCenter.isPlaying,
                  isLoading: audioCenter.isCurrentSurah(surah.number) &&
                      audioCenter.isLoading,
                );
              },
            )
          else
            SliverList.separated(
              itemCount: displayJuz.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final JuzModel juz = displayJuz[i];
                final juzNumber = juz.number;

                return JuzCard(
                  juz: juz,
                  onTap: () {
                    AnalyticsService.trackJuzSelected(juzNumber);
                    context.pushJuzReader(juz);
                  },
                  onPlay: () async {
                    AnalyticsService.trackJuzSelected(juzNumber);
                    await audioCenter.toggleJuz(juz);
                  },
                  isPlaying: audioCenter.isCurrentJuz(juzNumber) &&
                      audioCenter.isPlaying,
                  isLoading: audioCenter.isCurrentJuz(juzNumber) &&
                      audioCenter.isLoading,
                );
              },
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: bottomNavReserved + bottomInset + 12),
          ),
        ],
      ),
    );
  }
}

class _PinnedSegmentHeaderDelegate extends SliverPersistentHeaderDelegate {
  _PinnedSegmentHeaderDelegate({
    required this.minExtent,
    required this.maxExtent,
    required this.child,
  });

  @override
  final double minExtent;

  @override
  final double maxExtent;

  final Widget child;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedSegmentHeaderDelegate oldDelegate) {
    return minExtent != oldDelegate.minExtent ||
        maxExtent != oldDelegate.maxExtent ||
        child != oldDelegate.child;
  }
}
