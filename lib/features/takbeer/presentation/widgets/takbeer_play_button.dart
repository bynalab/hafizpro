import 'package:flutter/material.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';

class TakbeerPlayButton extends StatelessWidget {
  const TakbeerPlayButton({
    super.key,
    required this.isPlaying,
    required this.isLoading,
    required this.pulse,
    required this.ripple,
    required this.onTap,
  });

  final bool isPlaying;
  final bool isLoading;

  /// Button scale while playing.
  final Animation<double> pulse;

  /// Progress of the rings around the button, from 0 to 1.
  final Animation<double> ripple;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 180,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Ripple rings
          AnimatedBuilder(
            animation: ripple,
            builder: (_, __) => CustomPaint(
              size: const Size(180, 180),
              painter: _RipplePainter(
                progress: ripple.value,
                color: TakbeerColors.gold,
                active: isPlaying,
              ),
            ),
          ),

          // Glow halo
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: TakbeerColors.gold
                      .withValues(alpha: isPlaying ? 0.45 : 0.12),
                  blurRadius: isPlaying ? 36 : 16,
                  spreadRadius: isPlaying ? 6 : 2,
                ),
              ],
            ),
          ),

          // Button
          AnimatedBuilder(
            animation: pulse,
            builder: (_, child) => Transform.scale(
              scale: isPlaying ? pulse.value : 1.0,
              child: child,
            ),
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [TakbeerColors.goldLight, TakbeerColors.gold],
                    stops: [0.0, 1.0],
                  ),
                ),
                child: Center(
                  child: isLoading
                      ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                TakbeerColors.background),
                          ),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: TakbeerColors.background,
                          size: 60,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool active;

  const _RipplePainter(
      {required this.progress, required this.color, required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    if (!active) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3.0) % 1.0;
      canvas.drawCircle(
        center,
        maxR * t,
        Paint()
          ..color = color.withValues(alpha: (1.0 - t) * 0.38)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) =>
      old.progress != progress || old.active != active;
}
