import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/home/presentation/widgets/dashboard_feature_card.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:just_audio/just_audio.dart';

class NowPlayingCard extends StatelessWidget {
  final String title;
  final AudioPlayer audioPlayer;
  final VoidCallback onTap;
  final bool isLoading;

  const NowPlayingCard({
    super.key,
    required this.audioPlayer,
    required this.title,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return DashboardFeatureCard(
      onTap: onTap,
      background: DashboardPalette.cardPurple(context),
      title: context.l10n.dashboardNowPlayingTitle,
      right: Image.asset(
        'assets/img/headset_icon.png',
        width: 84,
        height: 84,
        fit: BoxFit.contain,
      ),
      child: StreamBuilder<PlayerState>(
        stream: audioPlayer.playerStateStream,
        builder: (context, snap) {
          final state = snap.data;
          final processingState =
              state?.processingState ?? audioPlayer.processingState;
          final playing = (state?.playing ?? audioPlayer.playing) &&
              processingState != ProcessingState.completed;

          return Row(
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: DashboardPalette.primaryText(context),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: DashboardPalette.primaryText(context),
                      ),
                    ),
                    // const SizedBox(height: 10),
                    // CumulativePlaylistProgressBar(
                    //   audioPlayer: audioPlayer,
                    //   minHeight: 4,
                    //   backgroundColor:
                    //       const Color(0xFF111827).withValues(alpha: 0.15),
                    //   valueColor: const Color(0xFF111827),
                    // ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        IconButton(
                          onPressed: !isLoading && audioPlayer.hasPrevious
                              ? () => audioPlayer.seekToPrevious()
                              : null,
                          icon: SvgPicture.asset(
                            'assets/icons/previous.svg',
                            width: 22,
                            height: 22,
                            colorFilter: ColorFilter.mode(
                              DashboardPalette.primaryText(context),
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (playing) {
                                    await audioPlayer.pause();
                                  } else {
                                    if (processingState ==
                                        ProcessingState.completed) {
                                      await audioPlayer.seek(Duration.zero,
                                          index: 0);
                                    }
                                    await audioPlayer.play();
                                  }
                                },
                          icon: isLoading
                              ? SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      DashboardPalette.primaryText(context),
                                    ),
                                  ),
                                )
                              : Icon(
                                  playing
                                      ? Icons.pause_circle_filled_rounded
                                      : Icons.play_circle_filled_rounded,
                                  size: 36,
                                ),
                        ),
                        IconButton(
                          onPressed: !isLoading && audioPlayer.hasNext
                              ? () => audioPlayer.seekToNext()
                              : null,
                          icon: SvgPicture.asset(
                            'assets/icons/next.svg',
                            width: 22,
                            height: 22,
                            colorFilter: ColorFilter.mode(
                              DashboardPalette.primaryText(context),
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
