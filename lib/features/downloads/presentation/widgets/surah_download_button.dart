import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/downloads/presentation/surah_download_actions.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_reciter_sheet.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Downloads a surah, shows the progress, then that it's on the phone. Tapping
/// again offers to cancel or delete it.
class SurahDownloadButton extends ConsumerStatefulWidget {
  const SurahDownloadButton({
    super.key,
    required this.surah,
    required this.reciterId,
  });

  final Surah surah;
  final String reciterId;

  @override
  ConsumerState<SurahDownloadButton> createState() =>
      _SurahDownloadButtonState();
}

class _SurahDownloadButtonState extends ConsumerState<SurahDownloadButton> {
  final _downloads = getIt<AudioDownloadService>();

  @override
  void initState() {
    super.initState();
    _downloads.loadDownloads(widget.reciterId);
  }

  @override
  void didUpdateWidget(SurahDownloadButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reciterId != widget.reciterId) {
      _downloads.loadDownloads(widget.reciterId);
    }
  }

  Future<void> _download() async {
    final settings = ref.read(settingsRepositoryProvider);
    final reciters = ref.read(reciterProvider.notifier);

    if (settings.downloadReciterExplained) {
      await SurahDownloadActions(widget.surah, widget.reciterId)
          .downloadNamingReciter(reciters);
      return;
    }

    final confirmed = await DownloadReciterSheet(surah: widget.surah)
        .openBottomSheet(context);
    if (confirmed != true || !mounted) return;

    await settings.setDownloadReciterExplained();
    // The reciter may have been changed on the sheet.
    await SurahDownloadActions(widget.surah, settings.reciterId).download();
  }

  @override
  Widget build(BuildContext context) {
    final surah = widget.surah;
    final actions = SurahDownloadActions(surah, widget.reciterId);
    final key = AudioDownloadService.keyFor(surah.number, widget.reciterId);

    return ListenableBuilder(
      listenable: Listenable.merge([
        _downloads.downloadProgress,
        _downloads.completedDownloads,
      ]),
      builder: (context, _) {
        final progress = _downloads.downloadProgress.value[key];
        final isDownloaded = _downloads.completedDownloads.value.contains(key);
        final accent = Theme.of(context).colorScheme.primary;

        if (progress != null) {
          return IconButton(
            tooltip: context.l10n.cancelDownloadTitle,
            onPressed: () => actions.cancel(context),
            icon: Stack(
              alignment: Alignment.center,
              children: [
                // Read aloud, the number would replace "Cancel Download".
                ExcludeSemantics(
                    child: SizedBox.square(
                  dimension: 26,
                  child: CircularProgressIndicator(
                    // Spins until the first part arrives.
                    value: progress == 0 ? null : progress,
                    strokeWidth: 2.4,
                    color: accent,
                    backgroundColor: accent.withValues(alpha: 0.2),
                  ),
                )),
                Icon(Icons.close_rounded, size: 14, color: accent),
              ],
            ),
          );
        }

        if (isDownloaded) {
          return IconButton(
            tooltip: context.l10n.deleteDownload,
            onPressed: () => actions.delete(context),
            icon: Icon(Icons.download_done_rounded, color: accent),
          );
        }

        return IconButton(
          tooltip: context.l10n.downloadSurah(surah.englishName),
          onPressed: _download,
          icon: Icon(
            Icons.download_rounded,
            color: DashboardPalette.secondaryText(context),
          ),
        );
      },
    );
  }
}
