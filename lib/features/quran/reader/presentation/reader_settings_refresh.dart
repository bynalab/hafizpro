import 'package:flutter/widgets.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

/// Shared follow-up when [QuranSettingsButton] closes and preferences changed.
///
/// Re-syncs alternate layouts (focus/mushaf), triggers a host rebuild, and
/// scrolls to the current playing index in **normal** list mode.
class ReaderSettingsRefresh {
  ReaderSettingsRefresh._();

  /// Runs [syncLayout] and [rebuild], then scrolls if reader mode is normal.
  static void apply({
    required bool Function() isMounted,
    required IStorageService storage,
    required int? Function() playingIndex,
    required VoidCallback syncLayout,
    required VoidCallback rebuild,
    required void Function(int index, {required bool animated})
        scrollToPlayingIndex,
  }) {
    if (!isMounted()) return;
    syncLayout();
    rebuild();

    final layout = ReadingPreferences.fromStorage(storage).readerViewMode;
    if (layout != QuranReaderViewMode.normal) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!isMounted()) return;
      final i = playingIndex();
      if (i != null) {
        scrollToPlayingIndex(i, animated: false);
      }
    });
  }
}
