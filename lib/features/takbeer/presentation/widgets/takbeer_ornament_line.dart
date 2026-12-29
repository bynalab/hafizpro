import 'package:flutter/material.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';

/// An ornament between two gold lines that fade out towards the edges.
class TakbeerOrnamentLine extends StatelessWidget {
  const TakbeerOrnamentLine({
    super.key,
    required this.lineOpacity,
    required this.spacing,
    required this.child,
  });

  final double lineOpacity;
  final double spacing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final faded = TakbeerColors.gold.withValues(alpha: 0);
    final solid = TakbeerColors.gold.withValues(alpha: lineOpacity);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(child: _GradientLine(colors: [faded, solid])),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: spacing),
            child: child,
          ),
          Expanded(child: _GradientLine(colors: [solid, faded])),
        ],
      ),
    );
  }
}

class _GradientLine extends StatelessWidget {
  const _GradientLine({required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      decoration: BoxDecoration(gradient: LinearGradient(colors: colors)),
    );
  }
}
