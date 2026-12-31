import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:just_audio/just_audio.dart';

class AudioLoopButton extends ConsumerWidget {
  const AudioLoopButton({
    super.key,
    required this.onBar,
    required this.mutedOnBar,
    required this.isDark,
    required this.onRepeatSelectedVerses,
  });

  final Color onBar;
  final Color mutedOnBar;
  final bool isDark;
  final Future<void> Function()? onRepeatSelectedVerses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioPlayer = ref.read(audioCenterProvider.notifier).audioPlayer;
    final range =
        ref.watch(audioCenterProvider.select((audio) => audio.repeatRange));

    return StreamBuilder<LoopMode>(
      stream: audioPlayer.loopModeStream,
      builder: (context, snap) {
        final loopMode = snap.data ?? LoopMode.off;
        final isLooping = loopMode != LoopMode.off;
        final isLoopingOne = loopMode == LoopMode.one;

        return Tooltip(
          message: range != null && loopMode == LoopMode.all
              ? AppLocalizations.of(context)!
                  .repeatVersesSelected(range.start, range.end)
              : loopMode == LoopMode.all
                  ? 'Repeat Surah'
                  : (loopMode == LoopMode.one ? 'Repeat Verse' : 'Repeat Off'),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () async {
                  final LoopMode next;
                  if (loopMode == LoopMode.off) {
                    next = LoopMode.all;
                  } else if (loopMode == LoopMode.all) {
                    next = LoopMode.one;
                  } else {
                    next = LoopMode.off;
                  }
                  await audioPlayer.setLoopMode(next);
                  if (context.mounted) {
                    AppMessenger.showLoopToast(context, next);
                  }
                },
                onLongPress: onRepeatSelectedVerses,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                icon: Icon(
                  Icons.repeat_rounded,
                  size: 24,
                  color: isLooping ? onBar : mutedOnBar,
                ),
              ),
              if (range != null && loopMode == LoopMode.all)
                _LoopCountBadge(
                  label: '${range.start}-${range.end}',
                  background: onBar,
                  isDark: isDark,
                )
              else if (isLoopingOne)
                _LoopCountBadge(
                  label: '1',
                  background: onBar,
                  isDark: isDark,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _LoopCountBadge extends StatelessWidget {
  final String label;
  final Color background;
  final bool isDark;

  const _LoopCountBadge({
    required this.label,
    required this.background,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isSingle = label.length == 1;
    return Positioned(
      top: 2,
      right: isSingle ? 2 : 0,
      child: Container(
        padding:
            EdgeInsets.symmetric(horizontal: isSingle ? 2 : 3, vertical: 2),
        decoration: BoxDecoration(
          color: background,
          shape: isSingle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isSingle ? null : BorderRadius.circular(8),
        ),
        constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: isSingle ? 9 : 8,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFF1D353B) : const Color(0xFF78B7C6),
            ),
          ),
        ),
      ),
    );
  }
}
