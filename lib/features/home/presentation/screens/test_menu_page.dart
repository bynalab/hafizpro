import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

import 'package:hafiz_test/features/home/presentation/widgets/continue_last_test_card.dart';
import 'package:hafiz_test/features/home/presentation/widgets/test_option_container.dart';
import 'package:hafiz_test/shared/widgets/circle_icon_button.dart';

class TestMenuPage extends StatelessWidget {
  const TestMenuPage({
    super.key,
    required this.onOpenSettings,
    required this.bottomSpace,
  });

  final VoidCallback onOpenSettings;

  /// Room for what floats over the bottom of the page.
  final double bottomSpace;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor =
        isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);
    final subtitleColor = const Color(0xFF9CA3AF);
    final lastTest = getIt<IStorageService>().getLastRead();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(18, 10, 18, bottomSpace),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  context.l10n.testMenuTitle,
                  style: GoogleFonts.cairo(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              CircleIconButton(
                icon: Icons.settings,
                tooltip: context.l10n.settings,
                onTap: onOpenSettings,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            context.l10n.testMenuSubtitle,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: subtitleColor,
            ),
          ),
          const SizedBox(height: 18),
          // Older versions could save an empty test, as verse 0.
          if (lastTest != null && lastTest.$2.numberInSurah > 0) ...[
            ContinueLastTestCard(lastRead: lastTest),
            const SizedBox(height: 14),
          ],
          TestOptionContainer(
            background:
                isDark ? const Color(0xFF4A2A34) : const Color(0xFFFADDE5),
            title: context.l10n.mainMenuSurahCardTitle,
            subtitle:
                '${context.l10n.testMenuOptionBySurahSubtitle} (${context.l10n.customSurahSelectTitle})',
            icon:
                const Icon(Icons.nights_stay_rounded, color: Color(0xFF9C2A5B)),
            onTap: () {
              context.pushRoute(const SurahListRoute());
            },
          ),
          const SizedBox(height: 14),
          TestOptionContainer(
            background:
                isDark ? const Color(0xFF243F46) : const Color(0xFF7CB7C6),
            title: context.l10n.mainMenuJuzCardTitle,
            subtitle: context.l10n.testMenuOptionByJuzSubtitle,
            icon: const Icon(Icons.mosque_rounded, color: Color(0xFF0A3A45)),
            onTap: () {
              context.pushRoute(const JuzListRoute());
            },
          ),
          const SizedBox(height: 14),
          TestOptionContainer(
            background:
                isDark ? const Color(0xFF3A2F27) : const Color(0xFFF7CFC7),
            title: context.l10n.testMenuOptionRandomTitle,
            subtitle: context.l10n.testMenuOptionRandomSubtitle,
            icon: const Icon(Icons.brightness_3_rounded,
                color: Color(0xFF9B4A3D)),
            onTap: () {
              context.pushRoute(TestBySurahRoute());
            },
          ),
          const SizedBox(height: 14),
          TestOptionContainer(
            background:
                isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            title:
                "${context.l10n.ayahFinderTitle} (${context.l10n.experimental})",
            subtitle: context.l10n.testMenuAyahFinderSubtitle,
            icon: const Icon(Icons.auto_awesome_rounded,
                color: Color(0xFF004B40)),
            onTap: () {
              context.pushRoute(const AyahFinderRoute());
            },
          ),
        ],
      ),
    );
  }
}
