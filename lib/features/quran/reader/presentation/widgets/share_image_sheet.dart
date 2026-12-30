import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_share_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Opens a sheet built with [ShareImageSheet]. Browsers can't share images, so
/// there it only says so.
Future<void> openShareImageSheet(BuildContext context, Widget sheet) async {
  if (kIsWeb) {
    AppMessenger.showSnackBar(context.l10n.verseShareWebUnsupported);
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => sheet,
  );
}

/// Shows an image before it's shared, with a Share button under it.
class ShareImageSheet extends StatefulWidget {
  const ShareImageSheet({
    super.key,
    required this.image,
    this.controls = const [],
  });

  final VerseShareImage image;

  /// What people can change about the image. Between it and the Share button.
  final List<Widget> controls;

  @override
  State<ShareImageSheet> createState() => _ShareImageSheetState();
}

class _ShareImageSheetState extends State<ShareImageSheet> {
  final _imageKey = GlobalKey();
  final _shareButtonKey = GlobalKey();
  var _isSharing = false;

  Future<void> _share() async {
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    final reference = widget.image.reference;
    final button =
        _shareButtonKey.currentContext!.findRenderObject()! as RenderBox;

    setState(() => _isSharing = true);
    try {
      final shared = await VerseShareController.share(
        image: _imageKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary,
        text: '$reference\n${l10n.appTitle}\nhttps://hafizpro.com',
        origin: button.localToGlobal(Offset.zero) & button.size,
      );
      if (shared && mounted) navigator.pop();
    } catch (e, st) {
      debugPrint('Sharing $reference failed: $e\n$st');
      // The message shows under the sheet, so close it first.
      if (mounted) navigator.pop();
      AppMessenger.showSnackBar(l10n.verseShareFailed);
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textColor = DashboardPalette.primaryText(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        MediaQuery.paddingOf(context).bottom + 14,
      ),
      decoration: BoxDecoration(
        color: DashboardPalette.isDark(context)
            ? const Color(0xFF161C1A)
            : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.shareAsImage,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Flexible(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SingleChildScrollView(
                child: FittedBox(
                  fit: BoxFit.fitWidth,
                  child: RepaintBoundary(key: _imageKey, child: widget.image),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...widget.controls,
          FilledButton.icon(
            key: _shareButtonKey,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.green500,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: _isSharing ? null : _share,
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(l10n.share),
          ),
        ],
      ),
    );
  }
}
