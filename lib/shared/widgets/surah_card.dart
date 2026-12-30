import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/shared/widgets/star_burst_icon.dart';

class SurahCard extends StatelessWidget {
  final Surah surah;
  final VoidCallback onTap;
  final bool showPlayButton;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool isLoading;

  /// Shown before the play button.
  final Widget? action;

  final bool isSelectionMode;
  final bool isSelected;
  final ValueChanged<bool?>? onSelectChanged;

  const SurahCard({
    super.key,
    required this.surah,
    required this.onTap,
    this.showPlayButton = true,
    this.onPlay,
    this.isPlaying = false,
    this.isLoading = false,
    this.action,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onSelectChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = DashboardPalette.isDark(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected && !isDark
              ? const Color(0xFFF3E8EA) // Muted light pink background
              : DashboardPalette.listTileBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF4A2A34) // Deep maroon border
                : DashboardPalette.listTileBorder(context),
            width: isSelected ? 1.6 : 1.0,
          ),
        ),
        child: Row(
          children: [
            StarburstIcon(text: '${surah.number}'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    surah.englishName,
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DashboardPalette.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    surah.englishNameTranslation,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: DashboardPalette.secondaryText(context),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelectionMode)
              Checkbox(
                value: isSelected,
                onChanged: onSelectChanged,
                activeColor: const Color(0xFF4A2A34), // Deep maroon
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              )
            else if (showPlayButton)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (action != null) ...[action!, const SizedBox(width: 4)],
                  GestureDetector(
                    onTap: isLoading ? null : (onPlay ?? onTap),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DashboardPalette.primaryText(context),
                          width: 1.4,
                        ),
                      ),
                      child: isLoading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  DashboardPalette.primaryText(context),
                                ),
                              ),
                            )
                          : Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: DashboardPalette.primaryText(context),
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
