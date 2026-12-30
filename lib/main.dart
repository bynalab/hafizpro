import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:hafiz_test/app.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_reminders.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/services/user_identification_service.dart';
import 'package:just_audio_background/just_audio_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web addresses like /surah/2 instead of /#/surah/2, so phones can open them.
  usePathUrlStrategy();

  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.bynalab.hafiz_test.channel.audio',
    androidNotificationChannelName: 'Hafiz Pro Audio',
    androidNotificationOngoing: true,
  );

  await setupLocator();

  try {
    await AdhkarReminders(getIt(), getIt()).scheduleAll();
  } catch (e) {
    if (kDebugMode) {
      print('Error scheduling adhkar reminders: $e');
    }
  }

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
    const ProviderScope(
      child: QuranHafiz(),
    ),
  );
}
