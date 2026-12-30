import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/routes/app_links.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/theme/app_theme.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/util/locale_notifier.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

final appRouter = AppRouter(navigatorKey: appNavigatorKey);

class QuranHafiz extends ConsumerStatefulWidget {
  const QuranHafiz({super.key});

  @override
  ConsumerState<QuranHafiz> createState() => _QuranHafizState();
}

class _QuranHafizState extends ConsumerState<QuranHafiz>
    with WidgetsBindingObserver {
  late final ThemeController _themeController;
  late final RouterConfig<Object> _routerConfig = appRouter.config(
    navigatorObservers: () => [AutoRouteObserver()],
    // Puts home under a page opened from a web link, so back has somewhere to go.
    includePrefixMatches: true,
    deepLinkBuilder: openAppLink,
    // A link starts over from home. The browser keeps its own history.
    rebuildStackOnDeepLink: !kIsWeb,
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
    getIt<NotificationService>().onAdhkarReminderTapped =
        (id) => appRouter.navigate(AdhkarListRoute(adhkarId: id));

    _restoreLocale();
  }

  Future<void> _restoreLocale() async {
    try {
      final settings = ref.read(settingsRepositoryProvider);
      if (settings.keepScreenAwake) {
        try {
          await WakelockPlus.enable();
        } catch (_) {}
      }

      final raw = settings.languageCode;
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
