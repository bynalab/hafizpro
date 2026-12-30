import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    super.key,
    required this.place,
    required this.onRemove,
  });

  final ReadingPlace place;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final surahName = findSurahByNumber(place.surahNumber).englishName;
    final verse = context.l10n.verseNumberLabel(place.ayahNumber);
    final juzNumber = place.juzNumber;
    final textColor = DashboardPalette.primaryText(context);

    return Material(
      color: DashboardPalette.cardPeach(context),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.pushReadingPlace(place),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 6),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Icon(Icons.menu_book_rounded, color: textColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.continueReadingTitle,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: DashboardPalette.secondaryText(context),
                      ),
                    ),
                    Text(
                      [
                        if (juzNumber != null)
                          context.l10n.juzNumberLabel(juzNumber),
                        surahName,
                        verse,
                      ].join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onRemove,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: DashboardPalette.secondaryText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
