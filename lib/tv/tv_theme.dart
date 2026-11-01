import 'package:flutter/material.dart';
import 'package:hafiz_test/util/app_colors.dart';

/// Brand colours for the 10-foot UI. TV screens use the dark palette the
/// phone app uses for its reader header and cards.
class TvPalette {
  TvPalette._();

  static const Color background = Color(0xFF0B0B0B);
  static const Color surface = Color(0xFF151A19);
  static const Color card = Color(0xFF1D353B);
  static const Color accent = Color(0xFF78B7C6);
  static const Color brand = AppColors.green500;
  static const Color focus = Color(0xFFD4AF37);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFFB8C4C2);
}

/// Keeps content inside the area every TV is guaranteed to show (5% overscan).
const EdgeInsets tvSafeArea =
    EdgeInsets.symmetric(horizontal: 48, vertical: 27);
