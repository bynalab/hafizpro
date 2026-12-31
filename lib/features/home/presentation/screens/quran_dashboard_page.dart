import 'package:hafiz_test/model/surah.model.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_dashboard_search.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/surah_download_button.dart';
import 'package:hafiz_test/features/quran/data/reading_place_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/analytics_service.dart';
// import 'package:hafiz_test/features/quran/lists/presentation/screens/surah_list_screen.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/home/presentation/widgets/search_field.dart';
import 'package:hafiz_test/shared/widgets/segmented_switch.dart';
import 'package:hafiz_test/shared/widgets/circle_icon_button.dart';
import 'package:hafiz_test/shared/widgets/juz_card.dart';
import 'package:hafiz_test/shared/widgets/surah_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/continue_reading_card.dart';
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
    required this.bottomSpace,
  });

  final int segmentIndex;
  final ValueChanged<int> onSegmentChanged;
  final TextEditingController searchController;
  final String query;
  final VoidCallback onOpenSettings;

  /// Room for what floats over the bottom of the page.
  final double bottomSpace;

  @override
  ConsumerState<QuranDashboardPage> createState() => _QuranDashboardPageState();
}

class _QuranDashboardPageState extends ConsumerState<QuranDashboardPage> {
  bool get _isSearching => widget.query.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final surahSearch = resolveSurahDashboardSearch(widget.query);
    final displaySurahs =
        widget.segmentIndex == 0 ? surahSearch.surahs : surahList;
    final displayJuz = _isSearching ? searchJuz(widget.query) : juzList;

    final progress = ref.watch(readingProgressRepositoryProvider);
    final places = ref.watch(readingPlaceRepositoryProvider);
    final place = places.get();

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
                    Expanded(
                      child: SearchField(
                        controller: widget.searchController,
                        hintText: widget.segmentIndex == 0
                            ? context.l10n.searchBySurahOrVerseHint
                            : context.l10n.searchByJuzHint,
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      icon: Icons.bookmark_border_rounded,
                      tooltip: context.l10n.bookmarksTitle,
                      onTap: () => context.pushRoute(const BookmarksRoute()),
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      icon: Icons.settings,
                      tooltip: context.l10n.settings,
                      onTap: widget.onOpenSettings,
                    ),
                  ],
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
                  if (place != null) ...[
                    ContinueReadingCard(
                      place: place,
                      onRemove: () async {
                        await places.removeNewest();
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  // const TakbeerCard(),
                  // const SizedBox(height: 10),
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
                    labels: [
                      context.l10n.segmentSurah,
                      context.l10n.segmentJuz
                    ],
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

                return _PlayableSurahCard(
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

                return _PlayableJuzCard(
                  juz: juz,
                  onTap: () {
                    AnalyticsService.trackJuzSelected(juzNumber);
                    context.pushJuzReader(juz);
                  },
                );
              },
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: widget.bottomSpace),
          ),
        ],
      ),
    );
  }
}

/// Only this card rebuilds when its surah starts or stops.
class _PlayableSurahCard extends ConsumerWidget {
  const _PlayableSurahCard({required this.surah, required this.onTap});

  final Surah surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (isPlaying, isLoading) = ref.watch(
      audioCenterProvider.select((audio) {
        final isCurrent = audio.isCurrentSurah(surah.number);
        return (isCurrent && audio.isPlaying, isCurrent && audio.isLoading);
      }),
    );

    return SurahCard(
      surah: surah,
      onTap: onTap,
      onPlay: () => ref.read(audioCenterProvider.notifier).toggleSurah(surah),
      isPlaying: isPlaying,
      isLoading: isLoading,
      action: kIsWeb
          ? null
          : SurahDownloadButton(
              surah: surah,
              reciterId: ref.watch(reciterProvider),
            ),
    );
  }
}

/// Only this card rebuilds when its juz starts or stops.
class _PlayableJuzCard extends ConsumerWidget {
  const _PlayableJuzCard({required this.juz, required this.onTap});

  final JuzModel juz;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (isPlaying, isLoading) = ref.watch(
      audioCenterProvider.select((audio) {
        final isCurrent = audio.isCurrentJuz(juz.number);
        return (isCurrent && audio.isPlaying, isCurrent && audio.isLoading);
      }),
    );

    return JuzCard(
      juz: juz,
      onTap: onTap,
      onPlay: () {
        AnalyticsService.trackJuzSelected(juz.number);
        ref.read(audioCenterProvider.notifier).toggleJuz(juz);
      },
      isPlaying: isPlaying,
      isLoading: isLoading,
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
