import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/services/rating_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

import '../test_helper.dart';

void main() {
  const channel = MethodChannel('dev.britannio.in_app_review');
  late IStorageService storage;
  late int requests;
  late List<Object?> openedStorePages;
  late bool isAvailable;

  String firstLaunch({required int hoursAgo}) =>
      DateTime.now().subtract(Duration(hours: hoursAgo)).toIso8601String();

  setUp(() async {
    await setupTestStorage();
    storage = await openTestStorage();
    GetIt.instance.registerSingleton<IStorageService>(storage);

    requests = 0;
    openedStorePages = [];
    isAvailable = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isAvailable') return isAvailable;
      if (call.method == 'requestReview') requests++;
      if (call.method == 'openStoreListing') {
        openedStorePages.add(call.arguments);
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    // Just enough use to be asked.
    await storage.setString('app_first_launch', firstLaunch(hoursAgo: 25));
    await storage.setInt('surahs_listened', 1);
  });

  tearDown(GetIt.instance.reset);

  int daysAgo(int days) =>
      DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;

  test('asks after one surah, and not again right after', () async {
    await RatingService.requestReviewIfDue();
    await RatingService.requestReviewIfDue();

    expect(requests, 1);
  });

  test('asks after three test verses', () async {
    await storage.setInt('surahs_listened', 0);
    await storage.setInt('test_sessions_completed', 3);

    await RatingService.requestReviewIfDue();

    expect(requests, 1);
  });

  test('asks after twenty verses read, right as they are saved', () async {
    await storage.setInt('surahs_listened', 0);

    // Closing the reader saves without waiting, then home asks.
    final save =
        storage.markSpecificAyahsAsRead(2, {for (var n = 1; n <= 20; n++) n});
    await RatingService.requestReviewIfDue();

    expect(requests, 1);
    // Storage closes after the test, so let the save finish.
    await save;
  });

  test('waits until the app has been used enough', () async {
    await storage.setInt('surahs_listened', 0);
    await storage.setInt('test_sessions_completed', 2);
    await storage.markSpecificAyahsAsRead(2, {for (var n = 1; n <= 19; n++) n});

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
  });

  test('waits a day after the first launch', () async {
    await storage.setString('app_first_launch', firstLaunch(hoursAgo: 23));

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
  });

  test('asks again after a month, every time', () async {
    await storage.setInt('last_rating_request', daysAgo(29));
    await RatingService.requestReviewIfDue();
    expect(requests, 0);

    for (var i = 1; i <= 5; i++) {
      await storage.setInt('last_rating_request', daysAgo(31));
      await RatingService.requestReviewIfDue();
      expect(requests, i);
    }
  });

  test('never asks someone who opened the store page from Settings', () async {
    await RatingService.openStorePage();
    expect(openedStorePages, ['6759380253']);

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
  });

  test('does not use up a request when the store is unavailable', () async {
    isAvailable = false;

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
    expect(storage.getInt('last_rating_request'), isNull);
  });
}
