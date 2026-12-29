import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/util/bismillah.dart';

/// The bismillah above a surah's first verse, highlighted while it is recited.
class BismillahLine extends StatelessWidget {
  const BismillahLine({super.key, required this.style, this.isCurrent});

  final TextStyle style;

  /// Leave null where the audio doesn't play the bismillah.
  final ValueListenable<bool>? isCurrent;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      Bismillah.glyph,
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      style: style,
    );
    final isCurrent = this.isCurrent;
    if (isCurrent == null) return text;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder(
      valueListenable: isCurrent,
      builder: (context, isCurrent, child) => Semantics(
        selected: isCurrent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isCurrent
                ? const Color(0xFF78B7C6)
                    .withValues(alpha: isDark ? 0.18 : 0.12)
                : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: child,
        ),
      ),
      child: text,
    );
  }
}
