import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reading_preferences_sheet.dart';

class QuranSettingsButton extends StatelessWidget {
  final VoidCallback onChanged;
  final bool isDark;

  const QuranSettingsButton({
    super.key,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => ReadingPreferencesSheet(onChanged: onChanged)
          .openBottomSheet(context),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            Icons.settings_rounded,
            size: 20,
            color: isDark ? Colors.white : const Color(0xFF111827),
          ),
        ),
      ),
    );
  }
}
