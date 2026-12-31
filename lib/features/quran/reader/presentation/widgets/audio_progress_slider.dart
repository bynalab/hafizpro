import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';

class AudioProgressSlider extends ConsumerWidget {
  const AudioProgressSlider({
    super.key,
    required this.isContextActive,
    required this.onBar,
    required this.isDark,
  });

  final bool isContextActive;
  final Color onBar;
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioPlayer = ref.read(audioCenterProvider.notifier).audioPlayer;
    return StreamBuilder<Duration>(
      stream: isContextActive
          ? audioPlayer.positionStream
          : const Stream<Duration>.empty(),
      builder: (context, snap) {
        final pos =
            isContextActive ? (snap.data ?? Duration.zero) : Duration.zero;
        final total = isContextActive
            ? (audioPlayer.duration ?? Duration.zero)
            : Duration.zero;
        final totalMs = total.inMilliseconds;
        final value =
            totalMs == 0 ? 0.0 : (pos.inMilliseconds / totalMs).clamp(0.0, 1.0);

        String fmt(Duration d) {
          final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
          final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
          return '$m:$s';
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              fmt(pos),
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: onBar,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 0,
                  ),
                  overlayShape: SliderComponentShape.noOverlay,
                  activeTrackColor: isDark ? Colors.white : AppColors.green500,
                  inactiveTrackColor: isDark
                      ? Colors.white.withValues(alpha: 0.30)
                      : AppColors.black500.withValues(alpha: 0.30),
                ),
                child: Slider(
                  value: value,
                  onChanged: isContextActive
                      ? (v) async {
                          final ms = (totalMs * v).round();
                          await audioPlayer.pause();
                          await audioPlayer.seek(
                            Duration(milliseconds: ms),
                          );
                        }
                      : null,
                  onChangeEnd: isContextActive
                      ? (v) async {
                          final ms = (totalMs * v).round();
                          await audioPlayer.seek(
                            Duration(milliseconds: ms),
                          );
                          await audioPlayer.play();
                        }
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 9),
            Text(
              fmt(total),
              style: GoogleFonts.manrope(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: onBar,
              ),
            ),
          ],
        );
      },
    );
  }
}
