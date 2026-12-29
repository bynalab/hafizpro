import 'package:flutter/foundation.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:in_app_review/in_app_review.dart';

class RatingService {
  static const String _appStoreId = '6759380253';

  static const String _keyHasRated = 'has_rated_app';
  static const String _keyLastRatingRequest = 'last_rating_request';
  static const String _keyTestSessionsCompleted = 'test_sessions_completed';
  static const String _keySurahsListened = 'surahs_listened';
  static const String _keyAppFirstLaunch = 'app_first_launch';

  static const int _minDaysSinceLaunch = 1;
  static const int _minSurahsListened = 1;
  static const int _minTestSessions = 3;
  static const int _minVersesRead = 20;

  /// Google may not show the card if asked more than about once a month.
  static const int _daysBetweenRequests = 30;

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

      await _storage.setInt(
          _keyLastRatingRequest, DateTime.now().millisecondsSinceEpoch);
      AnalyticsService.trackEvent('Review Requested');
      await review.requestReview();
    } catch (e) {
      debugPrint('Error requesting a review: $e');
    }
  }

  static bool get _isReviewDue {
    if (_storage.getBool(_keyHasRated) == true) return false;

    final now = DateTime.now();
    final firstLaunch =
        DateTime.tryParse(_storage.getString(_keyAppFirstLaunch) ?? '');
    if (firstLaunch == null ||
        now.difference(firstLaunch).inDays < _minDaysSinceLaunch) {
      return false;
    }

    final lastRequest = DateTime.fromMillisecondsSinceEpoch(
      _storage.getInt(_keyLastRatingRequest) ?? 0,
    );
    if (now.difference(lastRequest).inDays < _daysBetweenRequests) return false;

    final surahsListened = _storage.getInt(_keySurahsListened) ?? 0;
    final testSessions = _storage.getInt(_keyTestSessionsCompleted) ?? 0;
    return surahsListened >= _minSurahsListened ||
        testSessions >= _minTestSessions ||
        _storage.getTotalReadCount() >= _minVersesRead;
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

  /// Remembers when the app was first opened.
  static Future<void> initializeAppLaunch() async {
    if (_storage.getString(_keyAppFirstLaunch) == null) {
      await _storage.setString(
          _keyAppFirstLaunch, DateTime.now().toIso8601String());
    }
  }

  /// Opens the store page, where anyone can leave any rating.
  static Future<void> openStorePage() async {
    await InAppReview.instance.openStoreListing(appStoreId: _appStoreId);
    // The stores don't say who rated, so assume they did and stop asking.
    await _storage.setBool(_keyHasRated, true);
  }
}
