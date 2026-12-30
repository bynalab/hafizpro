import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_excerpt.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_excerpt_sheet.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// The menu on selected text, with "Share as image" after Copy.
class VerseTextMenu extends StatelessWidget {
  const VerseTextMenu({
    super.key,
    required this.text,
    required this.excerptOf,
  });

  /// The text that the menu belongs to.
  final EditableTextState text;

  /// The words to share for a selection, or null if there are none.
  final VerseExcerpt? Function(TextSelection selection) excerptOf;

  void _share(VerseExcerpt excerpt) {
    text.hideToolbar();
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
    final excerpt = selection.isValid && !selection.isCollapsed
        ? excerptOf(selection)
        : null;

    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: text.contextMenuAnchors,
      buttonItems: [
        ...buttons.take(1),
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
