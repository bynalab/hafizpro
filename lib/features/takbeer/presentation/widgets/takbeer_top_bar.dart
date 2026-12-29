import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';

class TakbeerTopBar extends StatelessWidget {
  const TakbeerTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: TakbeerColors.gold),
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          Text(
            'T A K B E E R   ·   ∞',
            style: GoogleFonts.inter(
              fontSize: 11,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w500,
              color: TakbeerColors.gold,
            ),
          ),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}
