import 'package:flutter/material.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/confirm_download_dialog.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/reciter_picker_sheet.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';

/// What the download buttons do, on the surah cards and in Downloads.
class SurahDownloadActions {
  const SurahDownloadActions(this.surah, this.reciterId);

  final Surah surah;
  final String reciterId;

  AudioDownloadService get _downloads => getIt<AudioDownloadService>();

  Future<void> download() async {
    if (await _downloads.downloadSurah(surah.number, reciterId)) return;

    // People may be on another screen by now.
    AppMessenger.showLocalizedSnackBar(
      (l10n) => l10n.downloadFailed(surah.englishName),
    );
  }

  /// Downloads and says whose recitation it is, with a way to change that.
  Future<void> downloadNamingReciter(ReciterController reciters) {
    AppMessenger.showLocalizedSnackBar(
      (l10n) => l10n.downloadingByReciter(
        surah.englishName,
        TarteelAudio.nameOf(reciterId),
      ),
      actionLabel: (l10n) => l10n.changeReciter,
      onAction: () => _downloadFromAnother(reciters),
    );
    return download();
  }

  /// Replaces this download when it's still running.
  Future<void> _downloadFromAnother(ReciterController reciters) async {
    final context = appNavigatorKey.currentContext;
    if (context == null) return;

    final selected = await ReciterPickerSheet(
      selected: reciterId,
    ).openBottomSheet(context);
    if (selected == null || selected.identifier == reciterId) return;

    await Future.wait([
      _downloads.cancelDownload(surah.number, reciterId),
      reciters.choose(selected.identifier),
      SurahDownloadActions(surah, selected.identifier)
          .downloadNamingReciter(reciters),
    ]);
  }

  Future<void> cancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDownloadDialog(
        title: context.l10n.cancelDownloadTitle,
        message: context.l10n.cancelDownloadConfirm(surah.englishName),
        noLabel: context.l10n.dialogNo,
        yesLabel: context.l10n.dialogYesCancel,
      ),
    );
    if (confirmed != true) return;
    await _downloads.cancelDownload(surah.number, reciterId);
  }

  Future<void> delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ConfirmDownloadDialog(
        title: context.l10n.deleteDownload,
        message: context.l10n.deleteDownloadConfirm(surah.englishName),
        noLabel: context.l10n.commonCancel,
        yesLabel: context.l10n.commonYes,
      ),
    );
    if (confirmed != true) return;
    await _downloads.deleteSurah(surah.number, reciterId);
  }
}
