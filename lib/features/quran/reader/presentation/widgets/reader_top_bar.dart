import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_back_button.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_settings_button.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

/// Teal reader header: back, title slot, settings.
class ReaderTopBar extends StatelessWidget {
  const ReaderTopBar({
    super.key,
    required this.isDark,
    required this.onBack,
    required this.center,
    required this.storage,
    required this.onSettingsChanged,
  });

  final bool isDark;
  final VoidCallback onBack;
  final Widget center;
  final IStorageService storage;
  final VoidCallback onSettingsChanged;

  static Color barColor(bool isDark) =>
      isDark ? const Color(0xFF1D353B) : const Color(0xFF78B7C6);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: barColor(isDark),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ReaderBackButton(isDark: isDark, onPressed: onBack),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: center,
                ),
              ),
              QuranSettingsButton(
                storage: storage,
                isDark: isDark,
                onChanged: onSettingsChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
