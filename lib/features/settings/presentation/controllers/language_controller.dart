import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';

final languageProvider =
    NotifierProvider<LanguageController, Locale>(LanguageController.new);

/// The language of the app. English until someone picks another.
class LanguageController extends Notifier<Locale> {
  @override
  Locale build() {
    final saved = ref.watch(settingsRepositoryProvider).languageCode;
    return AppLocalizations.supportedLocales.firstWhere(
      (locale) => locale.languageCode == saved,
      orElse: () => const Locale('en'),
    );
  }

  Future<void> choose(String code) async {
    await ref.read(settingsRepositoryProvider).setLanguageCode(code);
    state = Locale(code);
  }
}
