import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/sheet_option.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class ProgressTrackingSheet extends StatelessWidget {
  final String initialMode;
  final bool isDark;

  const ProgressTrackingSheet({
    super.key,
    required this.initialMode,
    required this.isDark,
  });

  Future<String?> openBottomSheet(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => this,
    );
  }

  @override
  Widget build(BuildContext context) {
    final panelBg = isDark ? const Color(0xFF121212) : Colors.white;
    final onPanel = isDark ? Colors.white : const Color(0xFF111827);

    return StatefulBuilder(
      builder: (context, setState) {
        String currentMode = initialMode;

        return SafeArea(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            decoration: BoxDecoration(
              color: panelBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.progressTrackingTitle,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: onPanel,
                  ),
                ),
                const SizedBox(height: 16),
                SheetOption(
                  title: context.l10n.progressTrackingSmartTitle,
                  description: context.l10n.progressTrackingSmartDescription,
                  icon: Icons.auto_awesome_rounded,
                  isSelected: currentMode == 'smart',
                  onTap: () => Navigator.of(context).pop('smart'),
                ),
                const SizedBox(height: 10),
                SheetOption(
                  title: context.l10n.progressTrackingManualTitle,
                  description: context.l10n.progressTrackingManualDescription,
                  icon: Icons.touch_app_rounded,
                  isSelected: currentMode == 'manual',
                  onTap: () => Navigator.of(context).pop('manual'),
                ),
                const SizedBox(height: 10),
                SheetOption(
                  title: context.l10n.progressTrackingOffTitle,
                  description: context.l10n.progressTrackingOffDescription,
                  icon: Icons.block_rounded,
                  isSelected: currentMode == 'off',
                  onTap: () => Navigator.of(context).pop('off'),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }
}
