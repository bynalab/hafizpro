import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/home/presentation/widgets/dashboard_feature_card.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ContinueLastTestCard extends StatelessWidget {
  const ContinueLastTestCard({super.key, required this.lastRead});

  final (Surah, Ayah) lastRead;

  @override
  Widget build(BuildContext context) {
    final surah = lastRead.$1;
    final ayah = lastRead.$2;

    return DashboardFeatureCard(
      background: DashboardPalette.cardTeal(context),
      title: context.l10n.dashboardContinueLastTestTitle,
      onTap: () {
        context.pushRoute(
          TestBySurahRoute(
            surahNumber: surah.number,
            ayahNumber: ayah.numberInSurah,
          ),
        );
      },
      right: Image.asset(
        'assets/img/quran_question_icon.png',
        width: 72,
        height: 72,
        fit: BoxFit.contain,
      ),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/img/brain.svg',
            width: 22,
            height: 22,
            colorFilter: ColorFilter.mode(
              DashboardPalette.primaryText(context),
              BlendMode.srcIn,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  surah.englishName,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: DashboardPalette.primaryText(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.verseNumberLabel(ayah.numberInSurah),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: DashboardPalette.secondaryText(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.arrow_forward,
            color: DashboardPalette.primaryText(context),
          ),
        ],
      ),
    );
  }
}
