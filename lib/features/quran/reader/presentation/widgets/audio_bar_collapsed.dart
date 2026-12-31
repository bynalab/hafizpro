import 'package:hafiz_test/services/audio_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/audio_play_pause_button.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';

class AudioBarCollapsed extends ConsumerWidget {
  const AudioBarCollapsed({
    super.key,
    required this.playingIndexListenable,
    required this.titleBuilder,
    required this.isContextActive,
    required this.onTogglePlayPause,
  });

  final ValueListenable<int?> playingIndexListenable;
  final String Function(int? index) titleBuilder;
  final bool isContextActive;
  final Future<void> Function() onTogglePlayPause;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioPlayer = ref.read(audioCenterProvider.notifier).audioPlayer;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF1D353B) : const Color(0xFF78B7C6);
    final onBar = isDark ? Colors.white : AppColors.black500;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Tooltip(
        message: AppLocalizations.of(context)!.audioPlayerTapToExpandSemantics,
        child: GestureDetector(
          onTap: () {
            ref
                .read(audioCenterProvider.notifier)
                .setUiState(AudioPlayerUiState.expanded);
          },
          child: Container(
            width: double.infinity,
            color: barBg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 32,
                    height: 4,
                    decoration: BoxDecoration(
                      color: onBar.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                StreamBuilder<Duration>(
                  stream: isContextActive
                      ? audioPlayer.positionStream
                      : const Stream<Duration>.empty(),
                  builder: (context, snap) {
                    final pos = isContextActive
                        ? (snap.data ?? Duration.zero)
                        : Duration.zero;
                    final total = isContextActive
                        ? (audioPlayer.duration ?? Duration.zero)
                        : Duration.zero;
                    final totalMs = total.inMilliseconds;
                    final value = totalMs == 0
                        ? 0.0
                        : (pos.inMilliseconds / totalMs).clamp(0.0, 1.0);

                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 3,
                      backgroundColor: onBar.withValues(alpha: 0.1),
                      valueColor: AlwaysStoppedAnimation<Color>(onBar),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
                  child: SafeArea(
                    top: false,
                    child: ValueListenableBuilder<int?>(
                      valueListenable: playingIndexListenable,
                      builder: (context, index, _) {
                        final title = titleBuilder(index);

                        return Row(
                          children: [
                            Icon(
                              Icons.arrow_circle_up_sharp,
                              color: onBar.withValues(alpha: 0.5),
                              size: 16,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: onBar,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            AudioPlayPauseButton(
                              isContextActive: isContextActive,
                              onBar: onBar,
                              isCollapsed: true,
                              onTogglePlayPause: onTogglePlayPause,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
