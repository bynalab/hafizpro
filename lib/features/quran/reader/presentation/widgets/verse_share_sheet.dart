import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_passage.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/share_image_sheet.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_stepper.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/translation.model.dart';
import 'package:hafiz_test/shared/widgets/segmented_switch.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Which text goes in the image. In the order of the switch.
enum VerseShareText { both, arabic, translation }

/// Shows the image of whole verses before it's shared, and picks its verses and
/// text.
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

  Future<void> openBottomSheet(BuildContext context) =>
      openShareImageSheet(context, this);

  @override
  ConsumerState<VerseShareSheet> createState() => _VerseShareSheetState();
}

class _VerseShareSheetState extends ConsumerState<VerseShareSheet> {
  late final String? _translator =
      translators[ref.read(settingsRepositoryProvider).translationId];

  late var _passage = VersePassage(
    surah: widget.surah,
    firstVerse: widget.verse,
    lastVerse: widget.verse,
  );
  late var _text =
      widget.showTranslation ? VerseShareText.both : VerseShareText.arabic;

  /// Null when there is no such [passage], which turns the button off.
  VoidCallback? _show(VersePassage? passage) {
    if (passage == null) return null;
    return () => setState(() => _passage = passage);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final translation = _passage.translation;
    final text = translation == null ? VerseShareText.arabic : _text;
    final first = _passage.firstVerse;
    final last = _passage.lastVerse;

    return ShareImageSheet(
      image: VerseShareImage(
        reference: _passage.reference,
        arabic: text == VerseShareText.translation ? null : _passage.arabic,
        translation: text == VerseShareText.arabic ? null : translation,
        translator: _translator,
      ),
      controls: [
        Text(
          _passage.isFull ? l10n.verseShareLimit : l10n.verseShareHint,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: DashboardPalette.secondaryText(context),
          ),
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
                  first == last ? null : _passage.copyWith(lastVerse: last - 1),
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
      ],
    );
  }
}
