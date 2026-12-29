import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';

const _kArabic =
    'اللهُ أَكْبَرُ، اللهُ أَكْبَرُ،\nلَا إِلَهَ إِلَّا اللهُ،\nوَاللهُ أَكْبَرُ، اللهُ أَكْبَرُ،\nوَلِلَّهِ الْحَمْدُ';

class TakbeerArabicText extends StatelessWidget {
  const TakbeerArabicText({super.key, required this.offset});

  /// Vertical drift in pixels.
  final Animation<double> offset;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: offset,
      builder: (_, child) =>
          Transform.translate(offset: Offset(0, offset.value), child: child),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          _kArabic,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: GoogleFonts.amiri(
            fontSize: 40,
            height: 1.75,
            color: TakbeerColors.cream,
          ),
        ),
      ),
    );
  }
}
