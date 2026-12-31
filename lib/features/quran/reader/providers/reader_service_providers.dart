import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';

/// Reader-specific Riverpod bindings.

/// [QuranViewModel] for one surah, keyed by [surahNumber].
///
/// Auto-disposes (and calls [QuranViewModel.dispose]) when nothing listens.
/// Hold with [ref.listenManual] in `State.initState` while the screen is open.
final quranReaderViewModelProvider =
    Provider.autoDispose.family<QuranViewModel, int>(
  (ref, surahNumber) {
    // Watching the audio here would make a new view model each time it changes.
    final viewModel = QuranViewModel(
      audioCenter: ref.read(audioCenterProvider.notifier),
      quran: ref.read(quranRepositoryProvider),
    );
    ref.listen(audioCenterProvider, viewModel.onAudioChanged);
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
      audioCenter: ref.read(audioCenterProvider.notifier),
    );
    ref.onDispose(viewModel.dispose);
    return viewModel;
  },
);
