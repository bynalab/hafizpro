import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/reciter_picker_sheet.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';

/// Explains, before the first download, that each reciter is downloaded
/// separately. Closes with true to go ahead with the reciter shown.
class DownloadReciterSheet extends ConsumerWidget {
  const DownloadReciterSheet({super.key, required this.surah});

  final Surah surah;

  Future<bool?> openBottomSheet(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => this,
    );
  }

  Future<void> _changeReciter(BuildContext context, WidgetRef ref) async {
    final reciters = ref.read(reciterProvider.notifier);
    final selected = await ReciterPickerSheet(
      selected: ref.read(reciterProvider),
    ).openBottomSheet(context);
    if (selected != null) await reciters.choose(selected.identifier);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final reciterId = ref.watch(reciterProvider);
    final textColor = DashboardPalette.primaryText(context);
    final mutedColor = DashboardPalette.secondaryText(context);

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        decoration: BoxDecoration(
          color: DashboardPalette.isDark(context)
              ? const Color(0xFF161C1A)
              : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.downloadSurah(surah.englishName),
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.reciter,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: mutedColor,
                          ),
                        ),
                        Text(
                          TarteelAudio.nameOf(reciterId),
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _changeReciter(context, ref),
                    child: Text(l10n.change),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.downloadReciterNote,
                style: GoogleFonts.inter(fontSize: 13, color: mutedColor),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.green500,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.download),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
