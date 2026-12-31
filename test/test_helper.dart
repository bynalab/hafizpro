import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/storage/hive_storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:hafiz_test/services/network.services.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/util/surah_picker.dart';

class MockIStorageService extends Mock implements IStorageService {
  @override
  Future<void> saveUserGuide() async {}
}

class MockNetworkServices extends Mock implements NetworkServices {}

class MockAudioServices extends Mock implements AudioServices {
  @override
  bool get isTakbeerActive => false;
}

/// Shows [initial] without a real player.
class FakeAudioCenter extends AudioCenter {
  FakeAudioCenter({this.initial = const AudioState(), this.player});

  final AudioState initial;
  final AudioPlayer? player;

  @override
  AudioState build() => initial;

  @override
  AudioPlayer get audioPlayer => player!;

  @override
  Future<void> onReciterChanged() async {}
}

class MockNotificationService extends Mock implements NotificationService {}

/// Nothing downloaded and nothing downloading, until a test says otherwise.
class MockAudioDownloadService extends Mock implements AudioDownloadService {
  @override
  final downloadProgress = ValueNotifier<Map<String, double>>({});

  @override
  final completedDownloads = ValueNotifier<Set<String>>({});

  @override
  Future<void> loadDownloads(String reciterId) async {}
}

class MockSurahPicker extends Mock implements SurahPicker {}

void setupTestLocator() {
  final getIt = GetIt.instance;
  getIt.reset();

  // Register test doubles
  final storage = MockIStorageService();
  when(storage.getReciterId).thenReturn('ar.alafasy');
  getIt.registerSingleton<IStorageService>(storage);
  getIt.registerSingleton<NetworkServices>(MockNetworkServices());
  getIt.registerSingleton<AudioServices>(MockAudioServices());
  getIt.registerSingleton<SurahPicker>(MockSurahPicker());
  getIt.registerSingleton<NotificationService>(MockNotificationService());
  getIt.registerSingleton<AudioDownloadService>(MockAudioDownloadService());
}

/// connectivity_plus has no implementation in unit/widget tests without this.
void setupMockConnectivity() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (MethodCall call) async {
    if (call.method == 'check') {
      return <String>['wifi'];
    }
    return null;
  });
}

void tearDownMockConnectivity() {
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null);
}

/// Points the app's real storage at an empty temporary folder. Call in `setUp`.
Future<void> setupTestStorage() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final directory = await Directory.systemTemp.createTemp('hafiz_test');

  messenger.setMockMethodCallHandler(channel, (_) async => directory.path);
  SharedPreferences.setMockInitialValues({});

  addTearDown(() async {
    await Hive.close();
    messenger.setMockMethodCallHandler(channel, null);
    await directory.delete(recursive: true);
  });
}

/// Opens the storage from [setupTestStorage]. Call again after `Hive.close()`
/// to test what is still there after a restart.
Future<IStorageService> openTestStorage() async {
  final storage = HiveStorageService();
  await storage.init(await SharedPreferences.getInstance());
  return storage;
}

void tearDownTestLocator() {
  GetIt.instance.reset();
}

void setupMockSharedPreferences() {
  SharedPreferences.setMockInitialValues({});
}
