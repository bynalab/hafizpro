import 'package:auto_route/auto_route.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_detail_page.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_list_page.dart';
import 'package:hafiz_test/features/bookmark/presentation/screens/bookmarks_page.dart';
import 'package:hafiz_test/features/quran/lists/presentation/screens/juz_list_screen.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_by_juz.dart';
import 'package:hafiz_test/features/home/presentation/screens/main_menu.dart';
import 'package:hafiz_test/features/ayah_finder/presentation/screens/ayah_finder_page.dart';
import 'package:hafiz_test/features/downloads/presentation/screens/download_manager_screen.dart';
import 'package:hafiz_test/features/home/presentation/screens/reading_insights_page.dart';
import 'package:hafiz_test/features/takbeer/presentation/screens/takbeer_screen.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/routes/pages/juz_reader_page.dart';
import 'package:hafiz_test/routes/pages/quran_reader_page.dart';
import 'package:hafiz_test/features/settings/presentation/screens/settings_screen.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:hafiz_test/features/quran/lists/presentation/screens/surah_list_screen.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_by_surah.dart';

part 'app_router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Screen|Page,Route')
class AppRouter extends RootStackRouter {
  AppRouter({super.navigatorKey});

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
        if (!kIsWeb)
          AutoRoute(page: SplashRoute.page, path: '/', initial: true),
        if (kIsWeb)
          AutoRoute(page: MainMenuRoute.page, path: '/', initial: true),
        if (!kIsWeb)
          CustomRoute(
            page: MainMenuRoute.page,
            path: '/home',
            transitionsBuilder: TransitionsBuilders.fadeIn,
            duration: const Duration(milliseconds: 900),
          ),
        CustomRoute(
          page: OnboardingRoute.page,
          path: '/onboarding',
          transitionsBuilder: TransitionsBuilders.fadeIn,
          duration: const Duration(milliseconds: 900),
        ),
        AutoRoute(page: BookmarksRoute.page, path: '/bookmarks'),
        AutoRoute(page: SurahListRoute.page, path: '/test/surahs'),
        AutoRoute(page: TestBySurahRoute.page, path: '/test/surah'),
        AutoRoute(page: JuzListRoute.page, path: '/test/juz'),
        AutoRoute(page: TestByJuzRoute.page, path: '/test/juz/:juzNumber'),
        AutoRoute(page: AyahFinderRoute.page, path: '/ayah-finder'),
        AutoRoute(page: SettingsRoute.page, path: '/settings'),
        // Browsers can't save audio, so the web app has no downloads page.
        if (kIsWeb)
          RedirectRoute(path: '/downloads', redirectTo: '/')
        else
          AutoRoute(page: DownloadManagerRoute.page, path: '/downloads'),
        AutoRoute(page: AdhkarListRoute.page, path: '/adhkar/:adhkarId'),
        AutoRoute(
          page: AdhkarDetailRoute.page,
          path: '/adhkar/:adhkarId/:initialIndex',
        ),
        AutoRoute(page: ReadingInsightsRoute.page, path: '/reading-insights'),
        AutoRoute(page: TakbeerRoute.page, path: '/takbeer'),
        // Key by path so replacing surah 2 with 3 builds a new page instead of
        // updating the old one in place with its cached view model.
        AutoRoute(
          page: QuranReaderRoute.page,
          path: '/surah/:surahNumber',
          usesPathAsKey: true,
        ),
        AutoRoute(
          page: JuzReaderRoute.page,
          path: '/juz/:juzNumber',
          usesPathAsKey: true,
        ),
      ];
}
