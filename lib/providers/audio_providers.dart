import 'package:flutter_riverpod/legacy.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/surah.services.dart';

/// App-wide [AudioCenter]. Use [ref.watch] in UI, [ref.read] in callbacks.
///
/// Owned by Riverpod (not GetIt). Rebuilds consumers when [ChangeNotifier.notifyListeners] runs.
final audioCenterProvider = ChangeNotifierProvider<AudioCenter>((ref) {
  return AudioCenter(
    audioServices: getIt<AudioServices>(),
    surahServices: getIt<SurahServices>(),
  );
});
