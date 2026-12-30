import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_passage.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_share_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_stepper.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/translation.model.dart';
import 'package:hafiz_test/shared/widgets/segmented_switch.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Which text goes in the image. In the order of the switch.
enum VerseShareText { both, arabic, translation }

/// Shows the image before it's shared, and picks its verses and text.
class VerseShareSheet extends ConsumerStatefulWidget {
  const VerseShareSheet({
    super.key,
    required this.surah,
    required this.verse,
    required this.showTranslation,
  });

  /// With all its verses.
  final Surah surah;

  /// Number of the verse to start with.
  final int verse;

  /// Whether to start with the translation, like the reader.
  final bool showTranslation;

  Future<void> openBottomSheet(BuildContext context) async {
    if (kIsWeb) {
      AppMessenger.showSnackBar(context.l10n.verseShareWebUnsupported);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => this,
    );
  }

  @override
  ConsumerState<VerseShareSheet> createState() => _VerseShareSheetState();
}

class _VerseShareSheetState extends ConsumerState<VerseShareSheet> {
  final _imageKey = GlobalKey();
  final _shareButtonKey = GlobalKey();

  late final String? _translator =
      translators[ref.read(settingsRepositoryProvider).translationId];

  late var _passage = VersePassage(
    surah: widget.surah,
    firstVerse: widget.verse,
    lastVerse: widget.verse,
  );

  late var _text =
      widget.showTranslation ? VerseShareText.both : VerseShareText.arabic;
  var _isSharing = false;

  /// Null when there is no such [passage], which turns the button off.
  VoidCallback? _show(VersePassage? passage) {
    if (passage == null) return null;
    return () => setState(() => _passage = passage);
  }

  Future<void> _share() async {
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    final button =
        _shareButtonKey.currentContext!.findRenderObject()! as RenderBox;

    setState(() => _isSharing = true);
    try {
      final shared = await VerseShareController.share(
        image: _imageKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary,
        text: '${_passage.reference}\n${l10n.appTitle}\nhttps://hafizpro.com',
        origin: button.localToGlobal(Offset.zero) & button.size,
      );
      if (shared && mounted) navigator.pop();
    } catch (e, st) {
      debugPrint('Sharing ${_passage.verseNumbers} failed: $e\n$st');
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
    final mutedColor = DashboardPalette.secondaryText(context);

    final translation = _passage.translation;
    final text = translation == null ? VerseShareText.arabic : _text;

    final first = _passage.firstVerse;
    final last = _passage.lastVerse;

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
                  child: RepaintBoundary(
                    key: _imageKey,
                    child: VerseShareImage(
                      width: 360,
                      reference: _passage.reference,
                      arabic: text == VerseShareText.translation
                          ? null
                          : _passage.arabic,
                      translation:
                          text == VerseShareText.arabic ? null : translation,
                      translator: _translator == null
                          ? null
                          : '${l10n.translationLabel}: $_translator',
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _passage.isFull ? l10n.verseShareLimit : l10n.verseShareHint,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 12, color: mutedColor),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: VerseStepper(
                  label: l10n.verseShareFrom,
                  verse: first,
                  onPrevious: _show(_passage.withVerseBefore),
                  onNext: _show(
                    first == last
                        ? null
                        : _passage.copyWith(firstVerse: first + 1),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: VerseStepper(
                  label: l10n.verseShareTo,
                  verse: last,
                  onPrevious: _show(
                    first == last
                        ? null
                        : _passage.copyWith(lastVerse: last - 1),
                  ),
                  onNext: _show(_passage.withVerseAfter),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (translation != null) ...[
            SegmentedSwitch(
              labels: [
                l10n.verseShareBoth,
                l10n.languageArabic,
                l10n.translationLabel,
              ],
              index: text.index,
              onChanged: (index) =>
                  setState(() => _text = VerseShareText.values[index]),
            ),
            const SizedBox(height: 12),
          ],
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
