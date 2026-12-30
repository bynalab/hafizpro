import 'package:flutter/material.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: DashboardPalette.iconButtonBg(context),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: DashboardPalette.primaryText(context)),
        ),
      ),
    );
  }
}
