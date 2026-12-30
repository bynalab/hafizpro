import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

/// Decides what a link like `https://app.hafizpro.com/surah/2?ayah=5` opens in
/// the phone app: the page, with home under it so back has somewhere to go.
///
/// Tapping an adhkar reminder works the same way: it opens those adhkar.
///
/// Links don't skip onboarding, and links we don't know open the app normally.
/// Which links reach the app is set in `AndroidManifest.xml` and in
/// `web/.well-known/`.
DeepLink openAppLink(PlatformDeepLink link) {
  if (kIsWeb) return link;

  final reminder = getIt<NotificationService>().takeLaunchAdhkarId();
  if (reminder != null) {
    return DeepLink([
      const MainMenuRoute(),
      AdhkarListRoute(adhkarId: reminder),
    ]);
  }

  // `/` is the app starting normally.
  if (link.path == '/') return link;

  final finishedOnboarding =
      getIt<IStorageService>().getString(OnboardingScreen.completedKey) ==
          'true';
  if (!finishedOnboarding || !link.isValid) return DeepLink.defaultPath;

  return DeepLink([
    const MainMenuRoute(),
    link.matches.last.toPageRouteInfo(),
  ]);
}
