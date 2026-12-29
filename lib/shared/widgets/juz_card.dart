import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/shared/widgets/star_burst_icon.dart';

class JuzCard extends StatelessWidget {
  final JuzModel juz;
  final VoidCallback onTap;
  final bool showPlayButton;
  final VoidCallback? onPlay;
  final bool isPlaying;
  final bool isLoading;

  const JuzCard({
    super.key,
    required this.juz,
    required this.onTap,
    this.showPlayButton = true,
    this.onPlay,
    this.isPlaying = false,
    this.isLoading = false,
  });

  String _pad2(int v) => v.toString().padLeft(2, '0');

  String _surahName(int surahNumber) {
    final s = surahList.firstWhere((x) => x.number == surahNumber);
    return s.englishName;
  }

  @override
  Widget build(BuildContext context) {
    final juzNumber = juz.number;
    final rangeText =
        '${_surahName(juz.startSurah)}(${_pad2(juz.startAyah)}) : ${_surahName(juz.endSurah)}(${_pad2(juz.endAyah)})';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: DashboardPalette.listTileBg(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: DashboardPalette.listTileBorder(context)),
        ),
        child: Row(
          children: [
            StarburstIcon(text: '$juzNumber'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    juz.name,
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: DashboardPalette.primaryText(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    rangeText,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: DashboardPalette.secondaryText(context),
                    ),
                  ),
                ],
              ),
            ),
            if (showPlayButton)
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
                          isPlaying ? Icons.pause : Icons.play_arrow_rounded,
                          color: DashboardPalette.primaryText(context),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
