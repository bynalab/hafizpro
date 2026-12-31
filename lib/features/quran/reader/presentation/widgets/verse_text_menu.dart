import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_excerpt.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_excerpt_sheet.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// The menu on selected text, with "Play from here" and "Share as image" after
/// Copy.
class VerseTextMenu extends StatelessWidget {
  const VerseTextMenu({
    super.key,
    required this.text,
    required this.excerptOf,
    this.playFrom,
  });

  /// The text that the menu belongs to.
  final EditableTextState text;

  /// The words to share for a selection, or null if there are none.
  final VerseExcerpt? Function(TextSelection selection) excerptOf;

  /// Plays from a selection, or null if it can't. Left out where each verse has
  /// its own play button.
  final VoidCallback? Function(TextSelection selection)? playFrom;

  /// Also clears the selection, because the Mushaf doesn't follow the audio
  /// while words are selected.
  void _close() {
    text.hideToolbar();
    text.widget.focusNode.unfocus();
  }

  void _play(VoidCallback play) {
    _close();
    play();
  }

  void _share(VerseExcerpt excerpt) {
    _close();
    if (!excerpt.fitsInImage) {
      AppMessenger.showLocalizedSnackBar((l10n) => l10n.verseShareTooLong);
      return;
    }
    // This menu is gone by now, so use the context of the text.
    VerseExcerptSheet(excerpt: excerpt).openBottomSheet(text.context);
  }

  @override
  Widget build(BuildContext context) {
    final buttons = text.contextMenuButtonItems;
    final selection = text.textEditingValue.selection;
    final hasWords = selection.isValid && !selection.isCollapsed;
    final excerpt = hasWords ? excerptOf(selection) : null;
    final play = hasWords ? playFrom?.call(selection) : null;

    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: text.contextMenuAnchors,
      buttonItems: [
        ...buttons.take(1),
        if (play != null)
          ContextMenuButtonItem(
            label: context.l10n.playFromHere,
            onPressed: () => _play(play),
          ),
        if (excerpt != null)
          ContextMenuButtonItem(
            label: context.l10n.shareAsImage,
            onPressed: () => _share(excerpt),
          ),
        ...buttons.skip(1),
      ],
    );
  }
}
