import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/services/surah.services.dart';

/// Reader-specific Riverpod bindings.

/// Singleton [SurahServices] from GetIt (load surah/ayah data).
final surahServicesProvider = Provider<SurahServices>(
  (ref) => getIt<SurahServices>(),
);

/// [QuranViewModel] for one surah, keyed by [surahNumber].
///
/// Auto-disposes (and calls [QuranViewModel.dispose]) when nothing listens.
/// Hold with [ref.listenManual] in `State.initState` while the screen is open.
final quranReaderViewModelProvider =
    Provider.autoDispose.family<QuranViewModel, int>(
  (ref, surahNumber) {
    // Inject with [ref.read]: [audioCenterProvider] notifies on every playback
    // UI tick. Watching here would dispose/recreate [QuranViewModel] and leave
    // the reader stuck on "Loading Surah..." while audio plays.
    final viewModel = QuranViewModel(
      audioCenter: ref.read(audioCenterProvider),
      surahService: ref.read(surahServicesProvider),
      progress: ref.read(readingProgressRepositoryProvider),
    );
    ref.onDispose(viewModel.dispose);
    return viewModel;
  },
);

/// [JuzReaderViewModel] for one juz, keyed by juz number.
final juzReaderViewModelProvider =
    Provider.autoDispose.family<JuzReaderViewModel, int>(
  (ref, juzNumber) {
    final viewModel = JuzReaderViewModel(
      juzNumber: juzNumber,
      audioCenter: ref.read(audioCenterProvider),
    );
    ref.onDispose(viewModel.dispose);
    return viewModel;
  },
);
