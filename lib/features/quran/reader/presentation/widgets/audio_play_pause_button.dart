import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:just_audio/just_audio.dart';

class AudioPlayPauseButton extends ConsumerWidget {
  const AudioPlayPauseButton({
    super.key,
    required this.isContextActive,
    required this.onBar,
    required this.isCollapsed,
    required this.onTogglePlayPause,
  });

  final bool isContextActive;
  final Color onBar;
  final bool isCollapsed;
  final Future<void> Function() onTogglePlayPause;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioPlayer = ref.read(audioCenterProvider.notifier).audioPlayer;
    final (isAudioLoading, isStalled) = ref.watch(
      audioCenterProvider.select((audio) => (audio.isLoading, audio.isStalled)),
    );

    return StreamBuilder<PlayerState>(
      stream: audioPlayer.playerStateStream,
      builder: (context, snap) {
        final isActuallyPlaying = snap.data?.playing ?? false;
        final playing = isContextActive && isActuallyPlaying;
        final isLoading = isContextActive && isAudioLoading;
        // Pausing still works while it waits for the internet.
        final showLoader = isLoading || (playing && isStalled);

        if (isCollapsed) {
          return GestureDetector(
            onTap: isLoading ? null : () => onTogglePlayPause(),
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: onBar, width: 1.5),
              ),
              child: showLoader
                  ? Padding(
                      padding: const EdgeInsets.all(6),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: onBar,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 20,
                      color: onBar,
                    ),
            ),
          );
        }

        return Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF0E0E0E)
                : const Color(0xFF111827),
          ),
          child: IconButton(
            onPressed: isLoading ? null : () => onTogglePlayPause(),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.expand(),
            icon: showLoader
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    playing ? Icons.pause : Icons.play_arrow,
                    size: 28,
                    color: Colors.white,
                  ),
          ),
        );
      },
    );
  }
}
