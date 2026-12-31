import 'package:hafiz_test/services/audio_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// What is playing, above the bottom menu. Tapping it opens the reader.
class NowPlayingBar extends ConsumerWidget {
  const NowPlayingBar({super.key});

  static const height = 56.0;

  void _openReader(BuildContext context, AudioState audio) {
    final juzNumber = audio.currentJuzNumber;
    if (juzNumber != null) {
      context.pushJuzReader(findJuzByNumber(juzNumber));
      return;
    }

    final surahNumber = audio.currentSurahNumber;
    if (surahNumber == null) return;

    final surah = findSurahByNumber(surahNumber);
    AnalyticsService.trackSurahSelected(surah.englishName, surah.number);
    context.pushSurahReader(surah);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioCenterProvider);
    final textColor = DashboardPalette.primaryText(context);
    final juzNumber = audio.currentJuzNumber;

    return Material(
      color: DashboardPalette.cardTeal(context),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openReader(context, audio),
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(Icons.graphic_eq_rounded, color: textColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      juzNumber == null
                          ? audio.currentSurahName ?? ''
                          : context.l10n.juzNumberLabel(juzNumber),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    Text(
                      context.l10n.dashboardNowPlayingTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: DashboardPalette.secondaryText(context),
                      ),
                    ),
                  ],
                ),
              ),
              const _PlayerControls(),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: audio.isLoading
                    ? null
                    : ref.read(audioCenterProvider.notifier).stop,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: DashboardPalette.secondaryText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerControls extends ConsumerWidget {
  const _PlayerControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = DashboardPalette.primaryText(context);
    final audio = ref.watch(audioCenterProvider);
    final player = ref.read(audioCenterProvider.notifier).audioPlayer;

    if (audio.isLoading) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: color),
        ),
      );
    }

    // Player buttons keep their order in right-to-left languages.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: StreamBuilder<int?>(
        stream: player.currentIndexStream,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              color: color,
              onPressed: player.hasPrevious ? player.seekToPrevious : null,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              color: color,
              iconSize: 28,
              onPressed: audio.isPlaying ? player.pause : player.play,
              icon: audio.isPlaying && audio.isStalled
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  : Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              color: color,
              onPressed: player.hasNext ? player.seekToNext : null,
              icon: const Icon(Icons.skip_next_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
