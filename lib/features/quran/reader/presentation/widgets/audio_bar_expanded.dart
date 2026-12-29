import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_loop_button.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_play_pause_button.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_progress_slider.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:just_audio/just_audio.dart';

class AudioBarExpanded extends StatelessWidget {
  const AudioBarExpanded({
    super.key,
    required this.audioCenter,
    required this.playingIndexListenable,
    required this.titleBuilder,
    required this.isContextActive,
    required this.speed,
    required this.onSpeedChanged,
    required this.onTogglePlayPause,
    required this.onRepeatSelectedVerses,
  });

  final AudioCenter audioCenter;
  final ValueListenable<int?> playingIndexListenable;
  final String Function(int? index) titleBuilder;
  final bool isContextActive;
  final double speed;
  final Future<void> Function(double nextSpeed) onSpeedChanged;
  final Future<void> Function() onTogglePlayPause;
  final Future<void> Function()? onRepeatSelectedVerses;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF1D353B) : const Color(0xFF78B7C6);
    final onBar = isDark ? Colors.white : AppColors.black500;
    final mutedOnBar =
        isDark ? Colors.white.withValues(alpha: 0.70) : AppColors.black600;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 18),
        color: barBg,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () {
                    audioCenter.setUiState(AudioPlayerUiState.collapsed);
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: onBar.withValues(alpha: 0.2),
                    ),
                    child: Icon(
                      Icons.arrow_circle_down_sharp,
                      color: onBar,
                      size: 22,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: ValueListenableBuilder<int?>(
                  valueListenable: playingIndexListenable,
                  builder: (context, index, _) {
                    final title = titleBuilder(index);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.cairo(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: onBar,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AudioProgressSlider(
                          audioCenter: audioCenter,
                          isContextActive: isContextActive,
                          onBar: onBar,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 16),
                        _MainControls(
                          audioCenter: audioCenter,
                          isContextActive: isContextActive,
                          onBar: onBar,
                          mutedOnBar: mutedOnBar,
                          isDark: isDark,
                          speed: speed,
                          onSpeedChanged: onSpeedChanged,
                          onTogglePlayPause: onTogglePlayPause,
                          onRepeatSelectedVerses: onRepeatSelectedVerses,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainControls extends StatelessWidget {
  const _MainControls({
    required this.audioCenter,
    required this.isContextActive,
    required this.onBar,
    required this.mutedOnBar,
    required this.isDark,
    required this.speed,
    required this.onSpeedChanged,
    required this.onTogglePlayPause,
    required this.onRepeatSelectedVerses,
  });

  final AudioCenter audioCenter;
  final bool isContextActive;
  final Color onBar;
  final Color mutedOnBar;
  final bool isDark;
  final double speed;
  final Future<void> Function(double nextSpeed) onSpeedChanged;
  final Future<void> Function() onTogglePlayPause;
  final Future<void> Function()? onRepeatSelectedVerses;

  @override
  Widget build(BuildContext context) {
    final audioPlayer = audioCenter.audioPlayer;
    return StreamBuilder<SequenceState?>(
      stream: audioPlayer.sequenceStateStream,
      builder: (context, _) {
        final hasPrevious = isContextActive && audioPlayer.hasPrevious;
        final hasNext = isContextActive && audioPlayer.hasNext;

        return Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () async {
                  final nextSpeed = speed == 2.0 ? 1.0 : speed + 0.5;
                  await onSpeedChanged(nextSpeed);
                },
                child: Text(
                  '${speed.toStringAsFixed(1)}x',
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: onBar,
                  ),
                ),
              ),
              IconButton(
                onPressed: hasPrevious ? audioPlayer.seekToPrevious : null,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                icon: SvgPicture.asset(
                  'assets/icons/previous.svg',
                  width: 30,
                  height: 30,
                  colorFilter: ColorFilter.mode(
                    isDark ? Colors.white : const Color(0xFF111827),
                    BlendMode.srcIn,
                  ),
                ),
              ),
              AudioPlayPauseButton(
                audioCenter: audioCenter,
                isContextActive: isContextActive,
                onBar: onBar,
                isCollapsed: false,
                onTogglePlayPause: onTogglePlayPause,
              ),
              IconButton(
                onPressed: hasNext ? audioPlayer.seekToNext : null,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                icon: SvgPicture.asset(
                  'assets/icons/next.svg',
                  width: 30,
                  height: 30,
                  colorFilter: ColorFilter.mode(
                    isDark ? Colors.white : const Color(0xFF111827),
                    BlendMode.srcIn,
                  ),
                ),
              ),
              AudioLoopButton(
                audioCenter: audioCenter,
                onBar: onBar,
                mutedOnBar: mutedOnBar,
                isDark: isDark,
                onRepeatSelectedVerses: onRepeatSelectedVerses,
              ),
            ],
          ),
        );
      },
    );
  }
}
