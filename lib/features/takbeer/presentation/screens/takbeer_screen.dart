import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/takbeer/data/takbeer_audio_service.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_arabic_text.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_hint.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_ornament_line.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_play_button.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_top_bar.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_transliteration.dart';
import 'package:hafiz_test/providers/audio_providers.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

@RoutePage()
class TakbeerScreen extends ConsumerStatefulWidget {
  const TakbeerScreen({super.key});

  @override
  ConsumerState<TakbeerScreen> createState() => _TakbeerScreenState();
}

class _TakbeerScreenState extends ConsumerState<TakbeerScreen>
    with TickerProviderStateMixin {
  final TakbeerAudioService _svc = TakbeerAudioService.instance;

  // ── Animation controllers ─────────────────────────────────────────────────
  late final AnimationController _bgSpinCtrl;
  late final AnimationController _fadeCtrl;
  late final AnimationController _floatCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _rippleCtrl;

  late final Animation<double> _fadeAnim;
  late final Animation<double> _floatAnim;
  late final Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();

    _svc.addListener(_onService);

    // Background star rotates one full turn every 90 seconds.
    _bgSpinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 90),
    )..repeat();

    // Fade-in on screen open.
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();

    // Gentle float: Arabic text drifts ±7 px every 3.2 s.
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -7, end: 7).animate(
      CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut),
    );

    // Play-button pulse.
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    // Ripple rings.
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    // Sync animations to current play state (e.g. if audio was already running).
    _syncAnimations();
  }

  void _onService() {
    if (!mounted) return;
    setState(() {});
    _syncAnimations();
  }

  void _syncAnimations() {
    if (_svc.isPlaying) {
      if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
      if (!_rippleCtrl.isAnimating) _rippleCtrl.repeat();
    } else {
      _pulseCtrl
        ..stop()
        ..animateTo(0, duration: const Duration(milliseconds: 300));
      _rippleCtrl
        ..stop()
        ..reset();
    }
  }

  @override
  void dispose() {
    _svc.removeListener(_onService);
    _bgSpinCtrl.dispose();
    _fadeCtrl.dispose();
    _floatCtrl.dispose();
    _pulseCtrl.dispose();
    _rippleCtrl.dispose();
    // NOTE: _svc (and its player) are NOT disposed — it's a singleton that
    // keeps playing while the user navigates back to the dashboard.
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TakbeerColors.background,
      body: Stack(
        children: [
          // Layer 1 – tiled repeating Islamic star pattern (static)
          const Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _TilePainter()),
            ),
          ),

          // Layer 2 – large rotating central ornament
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _bgSpinCtrl,
                builder: (_, __) => CustomPaint(
                  painter: _OrnamentPainter(
                    angle: _bgSpinCtrl.value * 2 * math.pi,
                  ),
                ),
              ),
            ),
          ),

          // Layer 3 – content
          Positioned.fill(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SafeArea(
                  child: Column(
                children: [
                  const TakbeerTopBar(),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TakbeerOrnamentLine(
                              lineOpacity: 0.35,
                              spacing: 16,
                              child: Image.asset(
                                'assets/img/logo.png',
                                height: 44,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.star_rounded,
                                  color: TakbeerColors.gold,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TakbeerArabicText(offset: _floatAnim),
                            const SizedBox(height: 16),
                            const TakbeerOrnamentLine(
                              lineOpacity: 0.5,
                              spacing: 14,
                              child: Text(
                                '✦',
                                style: TextStyle(
                                    color: TakbeerColors.gold, fontSize: 14),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const TakbeerTransliteration(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  TakbeerPlayButton(
                    isPlaying: _svc.isPlaying,
                    isLoading: _svc.isLoading,
                    pulse: _pulseAnim,
                    ripple: _rippleCtrl,
                    onTap: () => _svc.toggle(ref.read(audioCenterProvider)),
                  ),
                  const SizedBox(height: 16),
                  TakbeerHint(isPlaying: _svc.isPlaying),
                  const SizedBox(height: 36),
                ],
              )),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Painters
// ─────────────────────────────────────────────────────────────────────────────

class _TilePainter extends CustomPainter {
  const _TilePainter();

  static const _tile = 64.0;
  static const _r = _tile * 0.28;
  static const _innerR = _r * 0.42;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC9A84C).withValues(alpha: 0.07)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6;

    final cols = (size.width / _tile).ceil() + 1;
    final rows = (size.height / _tile).ceil() + 1;

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        _drawStar(canvas, paint, Offset(col * _tile, row * _tile), _r, _innerR);
      }
    }
  }

  static void _drawStar(
      Canvas canvas, Paint paint, Offset center, double r, double innerR) {
    const points = 8;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = (i * math.pi / points) - math.pi / 2;
      final radius = i.isEven ? r : innerR;
      final x = center.dx + radius * math.cos(a);
      final y = center.dy + radius * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_TilePainter _) => false;
}

class _OrnamentPainter extends CustomPainter {
  final double angle;
  const _OrnamentPainter({required this.angle});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.38;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    for (var i = 1; i <= 5; i++) {
      canvas.drawCircle(
        Offset.zero,
        r * i * 0.2,
        Paint()
          ..color = TakbeerColors.gold.withValues(alpha: 0.04)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7,
      );
    }

    _drawOctagram(canvas, r, fillAlpha: 0.05, strokeAlpha: 0.13);
    canvas.rotate(-angle * 0.5);
    _drawOctagram(canvas, r * 0.62, fillAlpha: 0.04, strokeAlpha: 0.10);

    canvas.restore();
  }

  static void _drawOctagram(Canvas canvas, double r,
      {required double fillAlpha, required double strokeAlpha}) {
    final innerR = r * 0.4;
    const points = 8;
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = (i * math.pi / points) - math.pi / 2;
      final radius = i.isEven ? r : innerR;
      final x = radius * math.cos(a);
      final y = radius * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()
          ..color = TakbeerColors.gold.withValues(alpha: fillAlpha)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = TakbeerColors.gold.withValues(alpha: strokeAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8);
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) => old.angle != angle;
}
