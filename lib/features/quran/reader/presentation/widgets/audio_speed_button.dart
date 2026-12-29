import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';

/// Shows the player's current speed. Each tap moves to the next one:
/// 1x, 1.5x, 2x, then back to 1x.
class AudioSpeedButton extends StatelessWidget {
  const AudioSpeedButton({
    super.key,
    required this.audioPlayer,
    required this.color,
  });

  final AudioPlayer audioPlayer;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: audioPlayer.speedStream,
      initialData: audioPlayer.speed,
      builder: (context, snapshot) {
        final speed = snapshot.data ?? 1.0;

        return GestureDetector(
          // The test screen shares this player and can set speeds above 2x.
          onTap: () => audioPlayer.setSpeed(speed >= 2.0 ? 1.0 : speed + 0.5),
          child: Text(
            '${speed.toStringAsFixed(1)}x',
            style: GoogleFonts.cairo(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        );
      },
    );
  }
}
