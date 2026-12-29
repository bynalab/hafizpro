import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';

const _kTranslit =
    'Allahu Akbar, Allahu Akbar,\nLa Ilaha Illallah,\nWallahu Akbar, Allahu Akbar,\nWa Lillahil Hamd.';

class TakbeerTransliteration extends StatelessWidget {
  const TakbeerTransliteration({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Text(
        _kTranslit,
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          fontSize: 16,
          height: 1.85,
          color: TakbeerColors.subtle,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
