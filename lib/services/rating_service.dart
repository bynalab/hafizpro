import 'package:flutter/foundation.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:in_app_review/in_app_review.dart';

class RatingService {
  static const String _appStoreId = '6759380253';

  static const String _keyHasRated = 'has_rated_app';
  static const String _keyRatingRequestCount = 'rating_request_count';
  static const String _keyLastRatingRequest = 'last_rating_request';
  static const String _keyTestSessionsCompleted = 'test_sessions_completed';
  static const String _keySurahsListened = 'surahs_listened';
  static const String _keyAppFirstLaunch = 'app_first_launch';
  static const String _keyDaysSinceFirstLaunch = 'days_since_first_launch';

  static const int _minTestSessions = 5;
  static const int _minSurahsListened = 3;
  static const int _minDaysSinceLaunch = 3;
  static const int _maxRatingRequests = 3;
  static const int _daysBetweenRequests = 7;

  static IStorageService get _storage => getIt<IStorageService>();

  /// Shows the store's own rating card once someone has used the app enough.
  ///
  /// Don't ask anything first, like how many stars: Apple and Google don't allow
  /// it. They also limit how often the card appears, and don't tell the
  /// app whether it did.
  static Future<void> requestReviewIfDue() async {
    if (kIsWeb || !_isReviewDue) return;

    try {
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;

      await _recordRequest();
      AnalyticsService.trackEvent('Review Requested');
      await review.requestReview();
    } catch (e) {
      debugPrint('Error requesting a review: $e');
    }
  }

  static bool get _isReviewDue {
    if (_storage.getBool(_keyHasRated) == true) return false;

    final requestCount = _storage.getInt(_keyRatingRequestCount) ?? 0;
    if (requestCount >= _maxRatingRequests) return false;

    final lastRequest = DateTime.fromMillisecondsSinceEpoch(
      _storage.getInt(_keyLastRatingRequest) ?? 0,
    );
    final daysSinceRequest = DateTime.now().difference(lastRequest).inDays;
    if (daysSinceRequest < _daysBetweenRequests) return false;

    final daysSinceLaunch = _storage.getInt(_keyDaysSinceFirstLaunch) ?? 0;
    if (daysSinceLaunch < _minDaysSinceLaunch) return false;

    final testSessions = _storage.getInt(_keyTestSessionsCompleted) ?? 0;
    final surahsListened = _storage.getInt(_keySurahsListened) ?? 0;
    return testSessions >= _minTestSessions ||
        surahsListened >= _minSurahsListened;
  }

  static Future<void> _recordRequest() async {
    final requestCount = _storage.getInt(_keyRatingRequestCount) ?? 0;
    await _storage.setInt(_keyRatingRequestCount, requestCount + 1);
    await _storage.setInt(
        _keyLastRatingRequest, DateTime.now().millisecondsSinceEpoch);
  }

  /// Track when user completes a test session
  static Future<void> trackTestSessionCompleted() async {
    final current = _storage.getInt(_keyTestSessionsCompleted) ?? 0;
    await _storage.setInt(_keyTestSessionsCompleted, current + 1);
  }

  /// Track when user listens to a surah
  static Future<void> trackSurahListened() async {
    final current = _storage.getInt(_keySurahsListened) ?? 0;
    await _storage.setInt(_keySurahsListened, current + 1);
  }

  /// Initialize app launch tracking
  static Future<void> initializeAppLaunch() async {
    // Set first launch date if not set
    if (_storage.getString(_keyAppFirstLaunch) == null) {
      await _storage.setString(
          _keyAppFirstLaunch, DateTime.now().toIso8601String());
    }

    // Update days since first launch
    final firstLaunchStr = _storage.getString(_keyAppFirstLaunch);
    if (firstLaunchStr != null) {
      final firstLaunch = DateTime.parse(firstLaunchStr);
      final daysSinceLaunch = DateTime.now().difference(firstLaunch).inDays;
      await _storage.setInt(_keyDaysSinceFirstLaunch, daysSinceLaunch);
    }
  }

  /// Opens the store page, where anyone can leave any rating.
  static Future<void> openStorePage() async {
    await InAppReview.instance.openStoreListing(appStoreId: _appStoreId);
    // The stores don't say who rated, so assume they did and stop asking.
    await _storage.setBool(_keyHasRated, true);
  }

  /// Get user engagement stats (for debugging)
  static Future<Map<String, int>> getEngagementStats() async {
    return {
      'testSessions': _storage.getInt(_keyTestSessionsCompleted) ?? 0,
      'surahsListened': _storage.getInt(_keySurahsListened) ?? 0,
      'daysSinceLaunch': _storage.getInt(_keyDaysSinceFirstLaunch) ?? 0,
      'ratingRequests': _storage.getInt(_keyRatingRequestCount) ?? 0,
      'hasRated': _storage.getBool(_keyHasRated) == true ? 1 : 0,
    };
  }
}
