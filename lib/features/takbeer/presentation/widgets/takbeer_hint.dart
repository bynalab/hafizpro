import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/takbeer/presentation/takbeer_colors.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class TakbeerHint extends StatelessWidget {
  const TakbeerHint({super.key, required this.isPlaying});

  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: Text(
        key: ValueKey(isPlaying),
        isPlaying ? context.l10n.takbeerLooping : context.l10n.takbeerPlayHint,
        style: GoogleFonts.inter(fontSize: 12, color: TakbeerColors.dimText),
      ),
    );
  }
}
