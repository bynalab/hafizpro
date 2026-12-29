import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ReaderAlternateLayoutCoordinator', () {
    test('syncWithMode normal disposes alternate controllers', () {
      final coordinator = ReaderAlternateLayoutCoordinator();
      coordinator.ensureFocus(0, 3);
      expect(coordinator.focusPageController, isNotNull);

      coordinator.syncWithMode(
        mode: QuranReaderViewMode.normal,
        playingIndex: null,
        focusPageCount: 3,
        mushafAyahs: const [],
      );

      expect(coordinator.focusPageController, isNull);
      expect(coordinator.mushafPageController, isNull);
      coordinator.dispose();
    });

    test('ensureFocus clamps page index', () {
      final coordinator = ReaderAlternateLayoutCoordinator();
      coordinator.ensureFocus(99, 2);
      expect(coordinator.focusPageIndex, 1);
      coordinator.dispose();
    });

    test('syncWithMode verseFocus uses playingIndex', () {
      final coordinator = ReaderAlternateLayoutCoordinator();
      coordinator.syncWithMode(
        mode: QuranReaderViewMode.verseFocus,
        playingIndex: 1,
        focusPageCount: 5,
        mushafAyahs: const [],
      );
      expect(coordinator.focusPageIndex, 1);
      expect(coordinator.focusPageController, isNotNull);
      expect(coordinator.mushafPageController, isNull);
      coordinator.dispose();
    });
  });
}
