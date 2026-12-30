import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/util/platform_config.dart';
import 'package:hafiz_test/features/adhkar/presentation/screens/adhkar_home_page.dart';
import 'package:hafiz_test/features/adhkar/presentation/widgets/adhkar_settings_sheet.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/features/home/presentation/screens/quran_dashboard_page.dart';
import 'package:hafiz_test/features/home/presentation/screens/test_menu_page.dart';
import 'package:hafiz_test/features/home/presentation/widgets/bottom_pill_nav.dart';
import 'package:hafiz_test/features/home/presentation/widgets/now_playing_bar.dart';

class MainMenuShell extends ConsumerStatefulWidget {
  const MainMenuShell({super.key});

  @override
  ConsumerState<MainMenuShell> createState() => _MainMenuShellState();
}

class _MainMenuShellState extends ConsumerState<MainMenuShell>
    with AutoRouteAwareStateMixin<MainMenuShell> {
  static const _bottomMargin = 18.0;
  static const _barGap = 8.0;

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

  @override
  void didPopNext() {
    // The screen just closed may have changed the reading place, the progress
    // or the last test.
    setState(() {});
    // A good moment to ask: nothing is being read or tested.
    unawaited(RatingService.requestReviewIfDue());
  }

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
    final audioCenter = ref.watch(audioCenterProvider);
    final hasPlayer = audioCenter.hasOpenPlayer;
    final bottomSpace = _bottomMargin +
        BottomPillNav.height +
        (hasPlayer ? NowPlayingBar.height + _barGap : 0) +
        12;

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
                    bottomSpace: bottomSpace,
                  ),
                  TestMenuPage(
                    onOpenSettings: _openSettings,
                    bottomSpace: bottomSpace,
                  ),
                  if (PlatformConfig.showOnAllPlatforms)
                    AdhkarHomePage(
                      onOpenSettings: () {
                        const AdhkarSettingsSheet().openBottomSheet(context);
                      },
                      bottomSpace: bottomSpace,
                    ),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, _bottomMargin),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasPlayer) ...[
                          NowPlayingBar(audioCenter: audioCenter),
                          const SizedBox(height: _barGap),
                        ],
                        BottomPillNav(
                          index: _tabIndex,
                          showAdhkar: PlatformConfig.showOnAllPlatforms,
                          onChanged: (i) => setState(() => _tabIndex = i),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    AnalyticsService.trackButtonClick('Settings', screen: 'Main Menu');
    context.pushRoute(const SettingsRoute());
  }
}
