import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hafiz_test/util/platform_config.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_home_page.dart';
import 'package:hafiz_test/features/adhkar/presentation/widgets/adhkar_settings_sheet.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/features/home/presentation/screens/quran_dashboard_page.dart';
import 'package:hafiz_test/features/home/presentation/screens/test_menu_page.dart';
import 'package:hafiz_test/features/home/presentation/widgets/bottom_pill_nav.dart';

class MainMenuShell extends StatefulWidget {
  const MainMenuShell({super.key});

  @override
  State<StatefulWidget> createState() => _MainMenuShellState();
}

class _MainMenuShellState extends State<MainMenuShell>
    with AutoRouteAwareStateMixin<MainMenuShell> {
  final _themeController = getIt<ThemeController>();

  int _tabIndex = 0;
  int _quranSegment = 0; // 0=Surah, 1=Juz

  DateTime? _lastBackPress;

  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();

    AnalyticsService.trackScreenView('Main Menu');
    _searchController.addListener(() {
      final next = _searchController.text;
      if (next == _query) return;
      setState(() => _query = next);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          _checkAndShowOfflineAudioPrompt();
        }
      });
    });
  }

  /// Back on home is a good moment to ask: nothing is being read or tested.
  @override
  void didPopNext() => unawaited(RatingService.requestReviewIfDue());

  void _checkAndShowOfflineAudioPrompt() {
    if (kIsWeb) return;

    final storage = getIt<IStorageService>();
    final hasSeen = storage.getBool('has_seen_offline_audio_prompt') ?? false;
    if (!hasSeen) {
      AppMessenger.showOfflineOnboardingPrompt();
      storage.setBool('has_seen_offline_audio_prompt', true);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (_tabIndex != 0) {
          setState(() => _tabIndex = 0);
          return;
        }

        final now = DateTime.now();
        final last = _lastBackPress;
        _lastBackPress = now;

        if (last != null && now.difference(last) < const Duration(seconds: 2)) {
          AnalyticsService.trackBackPress(fromScreen: 'Main Menu');
          SystemNavigator.pop();
          return;
        }

        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.green500,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              content: Semantics(
                liveRegion: true,
                label: context.l10n.mainMenuExitHint,
                child: Text(
                  context.l10n.mainMenuExitSnack,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
              duration: Duration(seconds: 2),
            ),
          );
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF0B0B0B)
            : Colors.white,
        body: SafeArea(
          child: Stack(
            children: [
              IndexedStack(
                index: _tabIndex,
                children: [
                  QuranDashboardPage(
                    segmentIndex: _quranSegment,
                    onSegmentChanged: (i) => setState(() => _quranSegment = i),
                    searchController: _searchController,
                    query: _query,
                    onOpenSettings: _openSettings,
                    onToggleTheme: _toggleTheme,
                  ),
                  TestMenuPage(
                    onOpenSettings: _openSettings,
                    onToggleTheme: _toggleTheme,
                  ),
                  if (PlatformConfig.showOnAllPlatforms)
                    AdhkarHomePage(
                      onOpenSettings: () {
                        const AdhkarSettingsSheet().openBottomSheet(context);
                      },
                      onToggleTheme: _toggleTheme,
                    ),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: BottomPillNav(
                    index: _tabIndex,
                    showAdhkar: PlatformConfig.showOnAllPlatforms,
                    onChanged: (i) => setState(() => _tabIndex = i),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    AnalyticsService.trackButtonClick('Settings', screen: 'Main Menu');
    await context.pushRoute(const SettingsRoute());
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _toggleTheme() async {
    final current = ThemeMode.values.byName(_themeController.mode);
    final next = current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    await _themeController.setMode(next.name);
    if (!mounted) return;
    setState(() {});
  }
}
