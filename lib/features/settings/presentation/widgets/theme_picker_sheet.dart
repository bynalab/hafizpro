import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/sheet_option.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ThemePickerSheet extends StatelessWidget {
  const ThemePickerSheet({super.key, required this.selected});

  final ThemeMode selected;

  Future<ThemeMode?> openBottomSheet(BuildContext context) {
    return showModalBottomSheet<ThemeMode>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => this,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF121212) : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.theme,
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 16),
            SheetOption(
              title: context.l10n.themeSystem,
              icon: Icons.brightness_auto_rounded,
              isSelected: selected == ThemeMode.system,
              onTap: () => Navigator.of(context).pop(ThemeMode.system),
            ),
            const SizedBox(height: 10),
            SheetOption(
              title: context.l10n.themeLight,
              icon: Icons.light_mode_rounded,
              isSelected: selected == ThemeMode.light,
              onTap: () => Navigator.of(context).pop(ThemeMode.light),
            ),
            const SizedBox(height: 10),
            SheetOption(
              title: context.l10n.themeDark,
              icon: Icons.dark_mode_rounded,
              isSelected: selected == ThemeMode.dark,
              onTap: () => Navigator.of(context).pop(ThemeMode.dark),
            ),
          ],
        ),
      ),
    );
  }
}
