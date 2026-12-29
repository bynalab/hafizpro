import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ReaderJuzTitleCenter extends StatelessWidget {
  const ReaderJuzTitleCenter({
    super.key,
    required this.juzNumber,
    required this.rangeSubtitle,
    required this.ayahCount,
    required this.isDark,
  });

  final int juzNumber;
  final String rangeSubtitle;
  final int ayahCount;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Juz $juzNumber',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16,
            height: 1.15,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          '$rangeSubtitle · ${context.l10n.testVersesCount(ayahCount)}',
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            height: 1.15,
            fontWeight: FontWeight.w600,
            color: isDark
                ? Colors.white.withValues(alpha: 0.75)
                : const Color(0xFF111827).withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}
