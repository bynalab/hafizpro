import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/home/presentation/widgets/pill_nav_item.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class BottomPillNav extends StatelessWidget {
  static const height = 60.0;

  final int index;
  final bool showAdhkar;
  final ValueChanged<int> onChanged;

  const BottomPillNav({
    super.key,
    required this.index,
    this.showAdhkar = true,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = DashboardPalette.isDark(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final targetWidth = showAdhkar ? 400.0 : 340.0;
        final responsiveWidth = min(targetWidth, constraints.maxWidth);

        return Container(
          width: responsiveWidth,
          height: height,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: DashboardPalette.pillBg(context),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Expanded(
                child: PillNavItem(
                  active: index == 0,
                  label: context.l10n.bottomNavQuran,
                  icon: SvgPicture.asset(
                    'assets/img/quran-01.svg',
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(
                      index == 0
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFFBFE7EA)
                              : AppColors.green500),
                      BlendMode.srcIn,
                    ),
                  ),
                  onTap: () => onChanged(0),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: PillNavItem(
                  active: index == 1,
                  label: context.l10n.bottomNavTest,
                  icon: SvgPicture.asset(
                    'assets/img/brain.svg',
                    width: 18,
                    height: 18,
                    colorFilter: ColorFilter.mode(
                      index == 1
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFFBFE7EA)
                              : AppColors.green500),
                      BlendMode.srcIn,
                    ),
                  ),
                  onTap: () => onChanged(1),
                ),
              ),
              if (showAdhkar) ...[
                const SizedBox(width: 4),
                Expanded(
                  child: PillNavItem(
                    active: index == 2,
                    label: context.l10n.bottomNavAdhkar,
                    icon: Icon(
                      Icons.spa_outlined,
                      size: 18,
                      color: index == 2
                          ? Colors.white
                          : (isDark
                              ? const Color(0xFFBFE7EA)
                              : AppColors.green500),
                    ),
                    onTap: () => onChanged(2),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
