import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:hafiz_test/features/home/presentation/screens/main_menu.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/theme/theme_controller.dart';
import 'package:just_audio/just_audio.dart';
import 'test_helper.dart';

class MockQuranRepository extends Mock implements QuranRepository {}

void main() {
  late AudioPlayer testAudioPlayer;

  setUp(() {
    setupTestLocator();
    setupMockSharedPreferences();
    setupMockConnectivity();

    final storage = GetIt.instance<IStorageService>() as MockIStorageService;
    when(() => storage.getString(OnboardingScreen.completedKey))
        .thenReturn('true');
    when(() => storage.getThemeMode()).thenReturn('system');
    when(() => storage.getBool(any())).thenReturn(false);
    when(() => storage.getBool('has_seen_offline_audio_prompt'))
        .thenReturn(true);
    when(() => storage.getLastRead()).thenReturn(null);
    when(() => storage.getBookmarks()).thenReturn([]);
    when(() => storage.getProgressTrackingMode()).thenReturn('off');
    when(() => storage.getCompletionPercentage()).thenReturn(0);
    when(() => storage.getTotalReadCount()).thenReturn(0);

    GetIt.instance.registerSingleton<ThemeController>(ThemeController());

    testAudioPlayer = AudioPlayer();
    final audio = GetIt.instance<AudioServices>() as MockAudioServices;
    when(() => audio.audioPlayer).thenReturn(testAudioPlayer);
  });

  tearDown(() async {
    await testAudioPlayer.dispose();
    tearDownMockConnectivity();
    tearDownTestLocator();
  });

  testWidgets('SplashScreen builds and navigates to MainMenu', (tester) async {
    final router = AppRouter(navigatorKey: appNavigatorKey);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranRepositoryProvider.overrideWithValue(MockQuranRepository()),
        ],
        child: MaterialApp.router(
          scaffoldMessengerKey: appScaffoldMessengerKey,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router.config(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Master the Quran, one Ayah at a time'), findsOneWidget);
    expect(
      find.text(
          "وَلَقَدْ يَسَّرْنَا الْقُرْآنَ لِلذِّكْرِ فَهَلْ مِن مُّدَّكِرٍ"),
      findsOneWidget,
    );

    // Splash navigates after 3s; allow fade transition without pumpAndSettle
    // (dashboard/audio listeners can prevent infinite settle).
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();

    expect(find.byType(MainMenu), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
