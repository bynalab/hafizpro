import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class DownloadSurahTile extends StatelessWidget {
  const DownloadSurahTile({
    super.key,
    required this.surah,
    required this.isDownloaded,
    required this.isDeleting,
    required this.progress,
    required this.onDownload,
    required this.onCancel,
    required this.onDelete,
  });

  final Surah surah;
  final bool isDownloaded;
  final bool isDeleting;

  /// From 0 to 1 while downloading, otherwise null.
  final double? progress;
  final VoidCallback onDownload;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent = theme.colorScheme.primary;
    const goldAccent = Color(0xFFD4AF37);
    final progress = this.progress;
    final isDownloading = progress != null;

    // Card backgrounds and borders optimized for zero drawing-lag
    final cardBg = isDark ? const Color(0xFF131716) : Colors.white;
    final cardBorder = isDark
        ? (isDownloaded
            ? primaryAccent.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.05))
        : (isDownloaded
            ? primaryAccent.withValues(alpha: 0.2)
            : Colors.black.withValues(alpha: 0.03));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: cardBorder,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Modern 8-Pointed Star (Rub el Hizb ۞) Index Badge
            Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: 0.785398, // 45 degrees
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isDownloaded
                          ? primaryAccent.withValues(alpha: 0.1)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.03)
                              : Colors.black.withValues(alpha: 0.02)),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDownloaded
                            ? goldAccent.withValues(alpha: 0.4)
                            : (isDark ? Colors.white12 : Colors.black12),
                        width: 1,
                      ),
                    ),
                  ),
                ),
                Text(
                  '${surah.number}',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDownloaded
                        ? primaryAccent
                        : (isDark ? Colors.white60 : Colors.black54),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),

            // Surah Text & Progress
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    surah.englishName,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: isDark ? Colors.white : const Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (isDownloading) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor:
                                  isDark ? Colors.grey[850] : Colors.grey[200],
                              color: primaryAccent,
                              minHeight: 5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${(progress * 100).toInt()}%',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: primaryAccent,
                          ),
                        ),
                      ],
                    ),
                  ] else if (isDownloaded) ...[
                    // Ready Offline Badge Pill
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: primaryAccent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  size: 12, color: primaryAccent),
                              const SizedBox(width: 4),
                              Text(
                                context.l10n.readyOffline,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: primaryAccent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      context.l10n.notDownloaded,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Actions Button Trigger
            if (isDownloading)
              IconButton(
                icon: const Icon(Icons.cancel_rounded, size: 28),
                color: Colors.redAccent.withValues(alpha: 0.8),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onCancel,
              )
            else if (isDownloaded)
              (isDeleting
                  ? const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 26),
                      color: Colors.redAccent.withValues(alpha: 0.8),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: onDelete,
                    ))
            else
              IconButton(
                icon: Icon(Icons.arrow_circle_down_rounded,
                    size: 28, color: primaryAccent),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: onDownload,
              ),
          ],
        ),
      ),
    );
  }
}
