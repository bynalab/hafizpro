import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';

class SegmentedSwitch extends StatelessWidget {
  final String leftLabel;
  final String rightLabel;
  final int index;
  final ValueChanged<int> onChanged;

  const SegmentedSwitch({
    super.key,
    required this.leftLabel,
    required this.rightLabel,
    required this.index,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DashboardPalette.segmentedBg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(0),
              child: _SegmentedItem(
                active: index == 0,
                label: leftLabel,
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(1),
              child: _SegmentedItem(
                active: index == 1,
                label: rightLabel,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedItem extends StatelessWidget {
  final bool active;
  final String label;

  const _SegmentedItem({required this.active, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDark = DashboardPalette.isDark(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active
            ? DashboardPalette.segmentedActiveBg(context)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: active && isDark
            ? Border.all(
                color: DashboardPalette.segmentedActiveBorder(context)
                    .withValues(alpha: 0.55),
                width: 1,
              )
            : null,
        boxShadow: active
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                )
              ]
            : [],
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: active
              ? AppColors.green500
              : DashboardPalette.secondaryText(context),
        ),
      ),
    );
  }
}
