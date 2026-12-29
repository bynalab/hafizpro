import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/util/bismillah.dart';

/// The bismillah above a surah's first verse, highlighted while it is recited.
class BismillahLine extends StatelessWidget {
  const BismillahLine({
    super.key,
    required this.style,
    required this.verseIndex,
    required this.current,
  });

  final TextStyle style;

  /// The verse it comes before.
  final int verseIndex;

  /// The verse that the bismillah being recited comes before.
  final ValueListenable<int?> current;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ValueListenableBuilder(
      valueListenable: current,
      builder: (context, current, child) {
        final isCurrent = current == verseIndex;
        return Semantics(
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
        );
      },
      child: Text(
        Bismillah.glyph,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: style,
      ),
    );
  }
}
