import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';

/// Whose downloads are listed. Offers to listen to that reciter when the app
/// plays someone else, because their downloads wouldn't be used.
class DownloadReciterCard extends ConsumerWidget {
  const DownloadReciterCard({
    super.key,
    required this.reciterId,
    required this.onChange,
  });

  final String reciterId;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isDark = DashboardPalette.isDark(context);
    final accent = Theme.of(context).colorScheme.primary;
    final textColor = DashboardPalette.primaryText(context);
    final mutedColor = DashboardPalette.secondaryText(context);
    final name = TarteelAudio.nameOf(reciterId);
    final listeningTo = ref.watch(reciterProvider);

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: isDark ? const Color(0xFF131716) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark
              ? accent.withValues(alpha: 0.15)
              : Colors.black.withValues(alpha: 0.04),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onChange,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.downloadsFor,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: mutedColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.downloadsPerReciter,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: mutedColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    l10n.change,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (listeningTo != reciterId)
            Container(
              color: accent.withValues(alpha: 0.08),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.listeningToReciter(TarteelAudio.nameOf(listeningTo)),
                    style: GoogleFonts.inter(fontSize: 13, color: textColor),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () =>
                        ref.read(reciterProvider.notifier).choose(reciterId),
                    child: Text(l10n.switchToReciter(name)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
