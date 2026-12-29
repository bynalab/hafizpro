import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:in_app_review/in_app_review.dart';

class RatingService {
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
  /// Don't show [RatingDialog] or ask anything first: Apple and Google don't
  /// allow it. They also limit how often the card appears, and don't tell the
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

  /// Show rating dialog
  static Future<void> showRatingDialog(BuildContext context) async {
    await _recordRequest();

    if (!context.mounted) return;

    // Show the rating dialog
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const RatingDialog(),
    );
  }

  /// Mark that user has rated the app
  static Future<void> markAsRated() async {
    await _storage.setBool(_keyHasRated, true);
  }

  /// Open app store for rating
  static Future<void> openAppStore() async {
    final InAppReview inAppReview = InAppReview.instance;

    if (!kIsWeb && Platform.isAndroid) {
      try {
        if (await inAppReview.isAvailable()) {
          await inAppReview.requestReview();
        }
      } catch (_) {}

      await inAppReview.openStoreListing();
      return;
    }

    if (await inAppReview.isAvailable()) {
      await inAppReview.requestReview();
    } else {
      await inAppReview.openStoreListing();
    }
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

class RatingDialog extends StatefulWidget {
  const RatingDialog({super.key});

  @override
  State<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  int selectedRating = 0;
  bool isSubmitting = false;
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            Icons.star_rounded,
            color: Theme.of(context).colorScheme.primary,
            size: 28,
          ),
          const SizedBox(width: 8),
          Text(
            context.l10n.ratingDialogTitle,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.ratingDialogPrompt,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return GestureDetector(
                onTap: () => setState(() => selectedRating = index + 1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    index < selectedRating ? Icons.star : Icons.star_border,
                    size: 40,
                    color: index < selectedRating
                        ? Colors.amber
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 24),
          if (selectedRating > 0) ...[
            Text(
              _getRatingMessage(selectedRating),
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _commentController,
              minLines: 2,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              decoration: InputDecoration(
                hintText: selectedRating >= 4
                    ? context.l10n.ratingDialogHintPositive
                    : context.l10n.ratingDialogHintNegative,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text(
            context.l10n.ratingDialogMaybeLater,
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.6),
            ),
          ),
        ),
        if (selectedRating > 0)
          ElevatedButton(
            onPressed: isSubmitting ? null : _handleRatingSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: isSubmitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(context.l10n.ratingDialogSubmit),
          ),
      ],
    );
  }

  String _getRatingMessage(int rating) {
    switch (rating) {
      case 1:
        return context.l10n.ratingMessage1;
      case 2:
        return context.l10n.ratingMessage2;
      case 3:
        return context.l10n.ratingMessage3;
      case 4:
        return context.l10n.ratingMessage4;
      case 5:
        return context.l10n.ratingMessage5;
      default:
        return '';
    }
  }

  Future<void> _handleRatingSubmit() async {
    setState(() => isSubmitting = true);

    try {
      final comment = _commentController.text.trim();
      final IStorageService storage = getIt<IStorageService>();
      final userId = storage.getString('user_id');

      AnalyticsService.trackEvent(
        'Rating Feedback Submitted',
        properties: {
          'stars': selectedRating,
          'comment': comment,
          'user_id': userId,
          'platform': kIsWeb ? 'web' : Platform.operatingSystem,
        },
      );

      if (selectedRating >= 4) {
        // High rating - open app store
        await RatingService.markAsRated();
        await RatingService.openAppStore();
      } else {
        // Low rating - mark as rated to avoid repeated requests
        await RatingService.markAsRated();
      }
    } catch (e) {
      debugPrint('Error handling rating: $e');
    } finally {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }
}
