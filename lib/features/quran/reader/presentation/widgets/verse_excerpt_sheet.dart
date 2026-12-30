import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_excerpt.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/share_image_sheet.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_share_image.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/model/translation.model.dart';

/// Shows the image of the words people selected, before it's shared.
class VerseExcerptSheet extends ConsumerWidget {
  const VerseExcerptSheet({super.key, required this.excerpt});

  final VerseExcerpt excerpt;

  Future<void> openBottomSheet(BuildContext context) =>
      openShareImageSheet(context, this);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final translation = excerpt.translation;

    return ShareImageSheet(
      image: VerseShareImage(
        reference: excerpt.passage.reference,
        arabic: excerpt.arabic,
        translation:
            translation == null ? null : [(number: null, text: translation)],
        translator:
            translators[ref.watch(settingsRepositoryProvider).translationId],
      ),
    );
  }
}
