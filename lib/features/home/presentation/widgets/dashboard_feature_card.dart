import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';

class DashboardFeatureCard extends StatelessWidget {
  final Color background;
  final String title;
  final Widget? trailingTitle;
  final Widget right;
  final Widget child;
  final VoidCallback? onTap;

  const DashboardFeatureCard({
    super.key,
    required this.background,
    required this.title,
    this.trailingTitle,
    required this.right,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: DashboardPalette.primaryText(context),
                  ),
                ),
                if (trailingTitle != null) trailingTitle!,
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: DashboardPalette.listTileBg(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: child,
                  ),
                ),
                const SizedBox(width: 12),
                right,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
