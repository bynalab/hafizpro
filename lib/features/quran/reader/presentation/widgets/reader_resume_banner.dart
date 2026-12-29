import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Offers to continue from the verse where reading last stopped.
class ReaderResumeBanner extends StatelessWidget {
  const ReaderResumeBanner({
    super.key,
    required this.ayahNumber,
    required this.onContinue,
    required this.onDismiss,
  });

  final int ayahNumber;
  final VoidCallback onContinue;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final cardBg = DashboardPalette.cardTeal(context);
    final primaryText = DashboardPalette.primaryText(context);

    return Container(
      width: double.infinity,
      color: cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.history_edu_rounded,
              size: 20, color: primaryText.withValues(alpha: 0.7)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.quranResumeReadingPrompt(ayahNumber),
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
          ),
          TextButton(
            onPressed: onContinue,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: const Color(0xFF78B7C6),
            ),
            child: Text(context.l10n.lastReadContinueButton),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded,
                size: 18, color: primaryText.withValues(alpha: 0.4)),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
