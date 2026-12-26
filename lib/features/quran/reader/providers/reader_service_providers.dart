import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/locator.dart';
import 'package:hafiz_test/quran/quran_viewmodel.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/surah.services.dart';

/// Riverpod pilot for surah/juz reader flows under [features/quran/reader/].
///
/// Long-lived services stay in GetIt; providers expose them to presentation
/// without manual listener wiring. Migrate screens here incrementally.
final audioCenterProvider = Provider<AudioCenter>(
  (ref) => getIt<AudioCenter>(),
);

final surahServicesProvider = Provider<SurahServices>(
  (ref) => getIt<SurahServices>(),
);

/// Per-surah view model for the reader. Disposed when the provider scope ends.
final quranReaderViewModelProvider =
    Provider.autoDispose.family<QuranViewModel, int>(
  (ref, surahNumber) {
    final viewModel = QuranViewModel(
      audioCenter: ref.watch(audioCenterProvider),
      surahService: ref.watch(surahServicesProvider),
    );
    ref.onDispose(viewModel.dispose);
    return viewModel;
  },
);