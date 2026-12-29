import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/theme/app_theme.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/locale_notifier.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/user_identification_service.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'package:wakelock_plus/wakelock_plus.dart';

final quranHafizKey = GlobalKey<_QuranHafizState>();
final appRouter = AppRouter(navigatorKey: appNavigatorKey);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.bynalab.hafiz_test.channel.audio',
    androidNotificationChannelName: 'Hafiz Pro Audio',
    androidNotificationOngoing: true,
  );

  await setupLocator();

  try {
    await getIt<AudioDownloadService>().init();
  } catch (e) {
    if (kDebugMode) {
      print('Error initializing AudioDownloadService: $e');
    }
  }

  try {
    // Initialize analytics
    await AnalyticsService.initialize();

    // Initialize user identification
    await UserIdentificationService.initializeUserIdentification();

    // Initialize rating service
    await RatingService.initializeAppLaunch();

    // Track app launch
    AnalyticsService.trackAppLaunch();
  } catch (e) {
    if (kDebugMode) {
      print('Error initializing services: $e');
    }
  }

  runApp(
    ProviderScope(
      child: QuranHafiz(key: quranHafizKey),
    ),
  );
}

class QuranHafiz extends StatefulWidget {
  const QuranHafiz({super.key});

  @override
  State<QuranHafiz> createState() => _QuranHafizState();
}

class _QuranHafizState extends State<QuranHafiz> with WidgetsBindingObserver {
  late final ThemeController _themeController;
  late final RouterConfig<Object> _routerConfig = appRouter.config(
    navigatorObservers: () => [AutoRouteObserver()],
    // Puts home under a page opened from a web link, so back has somewhere to go.
    includePrefixMatches: true,
  );
  bool _sessionEnded = false;

  ThemeMode get _themeMode {
    final mode = _themeController.mode;
    if (mode == 'light') return ThemeMode.light;
    if (mode == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  @override
  void initState() {
    super.initState();
    _themeController = getIt<ThemeController>();
    _themeController.addListener(_onThemeChanged);
    WidgetsBinding.instance.addObserver(this);

    _restoreLocale();
  }

  Future<void> _restoreLocale() async {
    try {
      final storage = getIt<IStorageService>();
      final keepScreenAwake = storage.getBool('keep_screen_awake') ?? false;
      if (keepScreenAwake) {
        try {
          await WakelockPlus.enable();
        } catch (_) {}
      }

      final raw = storage.getString('language');
      if (raw == null) return;
      const allowed = {'en', 'ar', 'ru', 'de', 'bn', 'tr'};
      if (!allowed.contains(raw)) return;
      appLocale.value = Locale(raw);
    } catch (_) {
      // Ignore locale restore errors.
    }
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Track app lifecycle changes
    switch (state) {
      case AppLifecycleState.resumed:
        AnalyticsService.trackAppLifecycle('App opened from minimised');
        AnalyticsService.trackSessionStart();
        _sessionEnded = false;
        break;
      case AppLifecycleState.paused:
        AnalyticsService.trackAppLifecycle('App sent to background');

        if (!_sessionEnded) {
          AnalyticsService.trackSessionEnd();
          _sessionEnded = true;
        }

        break;
      case AppLifecycleState.inactive:
        AnalyticsService.trackAppLifecycle('App transitioning');
        break;
      case AppLifecycleState.detached:
        AnalyticsService.trackAppLifecycle('App terminated');

        if (!_sessionEnded) {
          AnalyticsService.trackSessionEnd();
          _sessionEnded = true;
        }

        break;
      case AppLifecycleState.hidden:
        AnalyticsService.trackAppLifecycle('App hidden');
        break;
    }
  }

  @override
  void dispose() {
    _themeController.removeListener(_onThemeChanged);
    WidgetsBinding.instance.removeObserver(this);

    if (!_sessionEnded) {
      AnalyticsService.trackSessionEnd();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return MaterialApp.router(
          scaffoldMessengerKey: appScaffoldMessengerKey,
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _themeMode,
          locale: locale,
          supportedLocales: const [
            Locale('en'),
            Locale('ar'),
            Locale('ru'),
            Locale('de'),
            Locale('bn'),
            Locale('tr'),
          ],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _routerConfig,
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            if (!kIsWeb) return content;
            return _WebResponsiveWrapper(child: content);
          },
        );
      },
    );
  }

  void setLocale(Locale locale) {
    appLocale.value = locale;
  }
}

/// Web-specific wrapper that constrains app width for better desktop experience
class _WebResponsiveWrapper extends StatelessWidget {
  final Widget child;

  const _WebResponsiveWrapper({required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      color: isDark ? Color(0xFF0B0B0B) : AppColors.gray100,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 800.0, // Maximum width for web
          ),
          child: child,
        ),
      ),
    );
  }
}
