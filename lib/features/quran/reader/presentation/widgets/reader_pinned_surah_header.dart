import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sticky surah title while scrolling juz list (normal mode).
class ReaderPinnedSurahHeader extends StatelessWidget {
  const ReaderPinnedSurahHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 44,
        color: isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : const Color(0xFFF9FAFB),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: Text(
              title,
              key: ValueKey(title),
              style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
