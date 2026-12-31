import 'package:flutter/widgets.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/recitation_verification_service.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

extension ListenStartL10n on ListenStart {
  /// Why it isn't listening.
  String message(AppLocalizations l10n) => this == ListenStart.notAllowed
      ? l10n.listeningNotAllowed
      : l10n.listeningUnavailable;
}
