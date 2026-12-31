import 'package:flutter/foundation.dart';

/// The verse being played or shown, by its index in the reader. Null at the
/// start and during a bismillah.
class CurrentVerseNotifier extends ValueNotifier<int?> {
  CurrentVerseNotifier() : super(null);

  /// Moves the reader to a verse. Works for the current verse too, so the
  /// reader scrolls back to it.
  void goTo(int index) {
    if (value == index) {
      notifyListeners();
    } else {
      value = index;
    }
  }
}
