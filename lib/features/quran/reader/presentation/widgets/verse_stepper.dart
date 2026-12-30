import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// A verse number between a minus and a plus button. Leave a callback null to
/// turn its button off.
class VerseStepper extends StatelessWidget {
  const VerseStepper({
    super.key,
    required this.label,
    required this.verse,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final int verse;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final textColor = DashboardPalette.primaryText(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: DashboardPalette.segmentedBg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: context.l10n.previousVerse,
            onPressed: onPrevious,
            color: textColor,
            icon: const Icon(Icons.remove_rounded, size: 20),
          ),
          // Shrinks on narrow screens, instead of breaking the label in two.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: DashboardPalette.secondaryText(context),
                    ),
                  ),
                  Text(
                    '$verse',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.nextVerse,
            onPressed: onNext,
            color: textColor,
            icon: const Icon(Icons.add_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
