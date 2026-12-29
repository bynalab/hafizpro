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
    await storage.setInt('days_since_first_launch', 3);
    await storage.setInt('surahs_listened', 3);
  });

  tearDown(GetIt.instance.reset);

  int daysAgo(int days) =>
      DateTime.now().subtract(Duration(days: days)).millisecondsSinceEpoch;

  test('asks after three surahs, and not again right after', () async {
    await RatingService.requestReviewIfDue();
    await RatingService.requestReviewIfDue();

    expect(requests, 1);
    expect(storage.getInt('rating_request_count'), 1);
  });

  test('asks after five test verses', () async {
    await storage.setInt('surahs_listened', 0);
    await storage.setInt('test_sessions_completed', 5);

    await RatingService.requestReviewIfDue();

    expect(requests, 1);
  });

  test('waits until the app has been used enough', () async {
    await storage.setInt('surahs_listened', 2);
    await storage.setInt('test_sessions_completed', 4);

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
  });

  test('waits three days after the first launch', () async {
    await storage.setInt('days_since_first_launch', 2);

    await RatingService.requestReviewIfDue();

    expect(requests, 0);
  });

  test('asks again after a week, three times at most', () async {
    await storage.setInt('rating_request_count', 2);
    await storage.setInt('last_rating_request', daysAgo(6));
    await RatingService.requestReviewIfDue();
    expect(requests, 0);

    await storage.setInt('last_rating_request', daysAgo(8));
    await RatingService.requestReviewIfDue();
    expect(requests, 1);

    await storage.setInt('last_rating_request', daysAgo(8));
    await RatingService.requestReviewIfDue();
    expect(requests, 1);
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
    expect(storage.getInt('rating_request_count'), isNull);
  });
}
