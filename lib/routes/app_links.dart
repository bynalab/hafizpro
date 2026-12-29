import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

/// Decides what a link like `https://app.hafizpro.com/surah/2?ayah=5` opens in
/// the phone app: the page, with home under it so back has somewhere to go.
///
/// Links don't skip onboarding, and links we don't know open the app normally.
/// Which links reach the app is set in `AndroidManifest.xml` and in
/// `web/.well-known/`.
DeepLink openAppLink(PlatformDeepLink link) {
  // `/` is the app starting normally.
  if (kIsWeb || link.path == '/') return link;

  final finishedOnboarding =
      getIt<IStorageService>().getString(OnboardingScreen.completedKey) ==
          'true';
  if (!finishedOnboarding || !link.isValid) return DeepLink.defaultPath;

  return DeepLink([
    const MainMenuRoute(),
    link.matches.last.toPageRouteInfo(),
  ]);
}
