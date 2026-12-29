import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/home/presentation/widgets/dashboard_feature_card.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({super.key, required this.place});

  final ReadingPlace place;

  @override
  Widget build(BuildContext context) {
    final isDark = DashboardPalette.isDark(context);
    final surahName = findSurahByNumber(place.surahNumber).englishName;
    final verse = context.l10n.verseNumberLabel(place.ayahNumber);
    final juzNumber = place.juzNumber;

    return DashboardFeatureCard(
      background: DashboardPalette.cardPeach(context),
      title: context.l10n.continueReadingTitle,
      trailingTitle: GestureDetector(
        onTap: () {
          context.pushRoute(const BookmarksRoute());
        },
        child: Text(
          context.l10n.seeAllBookmarks,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: DashboardPalette.primaryText(context).withValues(alpha: 0.7),
            decoration: TextDecoration.underline,
          ),
        ),
      ),
      onTap: () => context.pushReadingPlace(place),
      right: Image.asset(
        'assets/img/open_book_glass_icon.png',
        width: 64,
        height: 64,
        fit: BoxFit.contain,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : Colors.white54,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.menu_book_rounded,
                size: 18, color: DashboardPalette.primaryText(context)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  juzNumber == null
                      ? surahName
                      : context.l10n.juzNumberLabel(juzNumber),
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DashboardPalette.primaryText(context),
                  ),
                ),
                Text(
                  juzNumber == null ? verse : '$surahName, $verse',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DashboardPalette.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.arrow_forward_ios_rounded,
              size: 14, color: DashboardPalette.primaryText(context)),
        ],
      ),
    );
  }
}
