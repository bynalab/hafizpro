import 'package:flutter/material.dart';

class DashboardPalette {
  static bool isDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Color segmentedActiveBorder(BuildContext context) {
    return isDark(context) ? const Color(0xFF2A6B6F) : Colors.transparent;
  }

  static Color searchBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF111111) : Colors.white;
  }

  static Color searchBorder(BuildContext context) {
    return isDark(context) ? const Color(0xFF242424) : const Color(0xFFE5E7EB);
  }

  static Color primaryText(BuildContext context) {
    return isDark(context) ? const Color(0xFFF3F4F6) : const Color(0xFF111827);
  }

  static Color secondaryText(BuildContext context) {
    return isDark(context) ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  }

  static Color segmentedBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF141414) : const Color(0xFFF3F4F6);
  }

  static Color segmentedActiveBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF1E1E1E) : Colors.white;
  }

  static Color listTileBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF101010) : Colors.white;
  }

  static Color listTileBorder(BuildContext context) {
    return isDark(context) ? const Color(0xFF2A2A2A) : const Color(0xFFE5E7EB);
  }

  static Color pillBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF2A6B6F) : const Color(0xFFBFE7EA);
  }

  static Color iconButtonBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF1A1A1A) : const Color(0xFFF2F2F2);
  }

  static Color pinnedHeaderBg(BuildContext context) {
    return isDark(context) ? const Color(0xFF0B0B0B) : Colors.white;
  }

  static Color cardPeach(BuildContext context) {
    return isDark(context) ? const Color(0xFF2D1B18) : const Color(0xFFF7CFC7);
  }

  static Color cardTeal(BuildContext context) {
    return isDark(context) ? const Color(0xFF182D2D) : const Color(0xFFBFE7EA);
  }

  static Color cardPurple(BuildContext context) {
    return isDark(context) ? const Color(0xFF2D182D) : const Color(0xFFE6BDEB);
  }

  static Color cardAmber(BuildContext context) {
    return isDark(context) ? const Color(0xFF2D2200) : const Color(0xFFFFF3CC);
  }
}
