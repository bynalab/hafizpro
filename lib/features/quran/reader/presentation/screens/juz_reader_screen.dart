import 'dart:async';

import 'package:hafiz_test/services/audio_state.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_entry.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/juz_reader_body.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_settings_refresh.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_juz_title_center.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_pinned_surah_header.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_scaffold_body.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_top_bar.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reading_progress_toast.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_place_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/surah_loader.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class JuzQuranView extends ConsumerStatefulWidget {
  final JuzModel juz;
  final int? initialAyahIndex;
  final int? initialSurahNumber;
  final int? initialAyahNumber;

  const JuzQuranView({
    super.key,
    required this.juz,
    this.initialAyahIndex,
    this.initialSurahNumber,
    this.initialAyahNumber,
  });

  @override
  ConsumerState<JuzQuranView> createState() => _JuzQuranViewState();
}

class _JuzQuranViewState extends ConsumerState<JuzQuranView> {
  ProviderSubscription<JuzReaderViewModel>? _viewModelSubscription;
  late final JuzReaderViewModel _viewModel;
  late final AudioCenter _audioCenter;
  late final QuranRepository _quran;
  late final ReadingPlaceRepository _places;
  late final ReadingProgressRepository _progress;
  ReadingProgressController? _progressController;
  late final AppLifecycleListener _lifecycle;

  /// Running while the reader hasn't been open long enough to count as reading.
  late final Timer _shortVisit;
  late final SettingsRepository _settings;

  JuzReaderViewModel get viewModel => _viewModel;

  final _storage = getIt<IStorageService>();

  bool _isLoading = true;
  bool _hasError = false;
  String _error = '';

  final _layout = ReaderAlternateLayoutCoordinator();

  List<JuzEntry> _entries = const [];

  /// The verses in [_entries], without titles and bismillahs.
  List<JuzAyah> _ayahs = const [];

  String _currentStickySurahTitle = '';

  String _pad2(int n) => n.toString().padLeft(2, '0');

  String _surahName(int surahNumber) {
    final idx = surahNumber - 1;
    if (idx < 0 || idx >= surahList.length) return 'Surah';
    return surahList[idx].englishName;
  }

  String get _rangeText {
    final j = widget.juz;
    return '${_surahName(j.startSurah)}(${_pad2(j.startAyah)}) : ${_surahName(j.endSurah)}(${_pad2(j.endAyah)})';
  }

  void _syncReaderModeWithView() {
    if (_ayahs.isEmpty) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.syncWithMode(
      mode: mode,
      playingIndex: viewModel.playingIndexNotifier.value ??
          viewModel.currentBismillahNotifier.value,
      focusPageCount: _ayahs.length,
      mushafAyahs: [for (final entry in _ayahs) entry.ayah],
    );
  }

  void _onPlayingIndexChangedForReader() {
    final idx = viewModel.playingIndexNotifier.value ??
        viewModel.currentBismillahNotifier.value;
    if (idx == null || _ayahs.isEmpty) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.followPlayingIndex(
      mode: mode,
      index: idx,
      focusPageCount: _ayahs.length,
      mushafAyahs: [for (final entry in _ayahs) entry.ayah],
      isMounted: () => mounted,
      onLayoutIndicesChanged: () => setState(() {}),
    );
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
      _error = '';
    });

    try {
      final surahs = await _quran.getSurahs([
        for (final range in widget.juz.surahRanges()) range.surahNumber,
      ]);
      if (!mounted) return;

      final entries = buildJuzEntries(widget.juz, surahs);
      setState(() {
        _entries = entries;
        _ayahs = entries.whereType<JuzAyah>().toList();
        _currentStickySurahTitle = _surahTitleAt(0);
        _isLoading = false;
      });
      _progressController = ReadingProgressController(
        verses: [
          for (final JuzAyah(:surah, :ayah) in _ayahs)
            (surah: surah.number, ayah: ayah.numberInSurah),
        ],
        repository: _progress,
        onProgressSaved: _onProgressSaved,
        trackingMode: _progress.trackingMode,
      );

      _syncReaderModeWithView();
      if (mounted) setState(() {});

      final reciter = TarteelAudio.reciterForId(_settings.reciterId);
      if (reciter?.isSurahBySurah == true &&
          _audioCenter.current.uiState == AudioPlayerUiState.hidden) {
        _audioCenter.setUiState(AudioPlayerUiState.expanded);
      }

      viewModel.setEntryIndexMap([
        for (final (index, entry) in entries.indexed)
          if (entry is JuzAyah) index,
      ]);
      viewModel.itemPositionsListener.itemPositions
          .addListener(_onPositionsChanged);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        final position = viewModel.initialPosition(
          initialAyahIndex: widget.initialAyahIndex,
          initialSurahNumber: widget.initialSurahNumber,
          initialAyahNumber: widget.initialAyahNumber,
          ayahs: _ayahs,
        );

        _showPosition(position, animated: false);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _error = e.toString();
      });
    }
  }

  void _onProgressSaved(int index) {
    // Leaving can save during a build, so show the message after it.
    Future.microtask(() {
      if (!mounted) return;
      setState(() {});
      ReadingProgressToast.show(
        context,
        controller: _progressController!,
        surahName: _ayahs[index].surah.englishName,
        ayahNumber: _ayahs[index].ayah.numberInSurah,
      );
    });
  }

  @override
  void initState() {
    super.initState();

    _viewModel = ref.read(juzReaderViewModelProvider(widget.juz.number));
    _audioCenter = ref.read(audioCenterProvider.notifier);
    _quran = ref.read(quranRepositoryProvider);
    _places = ref.read(readingPlaceRepositoryProvider);
    _shortVisit = Timer(
      ReadingPlaceRepository.shortestVisit(widget.juz.ayahCount),
      () {},
    );
    _progress = ref.read(readingProgressRepositoryProvider);
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        _progressController?.saveInBackground();
        _savePlace();
      },
    );
    _settings = ref.read(settingsRepositoryProvider);

    _viewModelSubscription = ref.listenManual(
      juzReaderViewModelProvider(widget.juz.number),
      (_, __) {},
    );

    _viewModel.playingIndexNotifier
        .addListener(_onPlayingIndexChangedForReader);
    _viewModel.currentBismillahNotifier
        .addListener(_onPlayingIndexChangedForReader);
    ref.listenManual(
      audioCenterProvider.select(
        (audio) =>
            audio.isCurrentJuz(widget.juz.number) ? audio.juzPosition : null,
      ),
      (_, position) => _onJuzAudioMoved(position),
    );
    _load();
  }

  /// Remembers the verse on screen for "Continue reading". Called when leaving
  /// the reader or the app, which may be closed from there.
  void _savePlace() {
    if (_shortVisit.isActive || _ayahs.isEmpty) return;

    final verse = _layout.verseOnScreen(
      mode: ReadingPreferences.fromStorage(_storage).readerViewMode,
      currentVerse: viewModel.playingIndexNotifier.value ??
          viewModel.currentBismillahNotifier.value,
      listPositions: viewModel.itemPositionsListener.itemPositions.value,
      // A title or bismillah counts as the verse after it.
      verseAtRow: (row) =>
          (_entries.skip(row).whereType<JuzAyah>().firstOrNull ?? _ayahs.last)
              .index,
    );
    if (verse == null) return;

    final JuzAyah(:surah, :ayah) = _ayahs[verse];
    _places.save(
      ReadingPlace(
        surahNumber: surah.number,
        ayahNumber: ayah.numberInSurah,
        juzNumber: widget.juz.number,
      ),
    );
  }

  @override
  void dispose() {
    _shortVisit.cancel();
    _lifecycle.dispose();
    _progressController?.dispose();
    _viewModel.playingIndexNotifier
        .removeListener(_onPlayingIndexChangedForReader);
    _viewModel.currentBismillahNotifier
        .removeListener(_onPlayingIndexChangedForReader);
    viewModel.itemPositionsListener.itemPositions
        .removeListener(_onPositionsChanged);
    _viewModelSubscription?.close();
    _layout.dispose();
    super.dispose();
  }

  void _onJuzAudioMoved(JuzPosition? position) {
    if (!mounted) return;
    final isReloading = position == null &&
        _audioCenter.current.isCurrentJuz(widget.juz.number);
    if (isReloading) return;

    _showPosition(position, animated: true);
  }

  void _showPosition(JuzPosition? position, {required bool animated}) {
    final layoutMode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    final scrollList = layoutMode == QuranReaderViewMode.normal;

    if (scrollList && !viewModel.itemScrollController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showPosition(position, animated: animated);
      });
      return;
    }

    viewModel.showPosition(
      position,
      animated: animated,
      scrollList: scrollList,
    );
  }

  String _titleForGlobalIndex(int? index) {
    if (index == null || index < 0 || index >= _ayahs.length) {
      return 'Juz ${widget.juz.number}';
    }

    final entry = _ayahs[index];
    return '${entry.surah.englishName}: ${entry.ayah.numberInSurah}';
  }

  /// The surah that the row at [index] belongs to.
  String _surahTitleAt(int index) =>
      _entries.take(index + 1).whereType<JuzSurahTitle>().lastOrNull?.title ??
      '';

  void _onPositionsChanged() {
    if (!mounted) return;
    final positions = viewModel.itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return;

    final visible = positions.where((p) => p.itemTrailingEdge > 0).toList()
      ..sort((a, b) => a.itemLeadingEdge.compareTo(b.itemLeadingEdge));

    if (visible.isEmpty) return;

    final title = _surahTitleAt(visible.first.index);
    if (title.isEmpty || title == _currentStickySurahTitle) return;
    setState(() => _currentStickySurahTitle = title);
  }

  Future<void> _onPlayPressed(int globalIndex) async {
    await viewModel.onAyahPlayPressed(widget.juz, globalIndex);
  }

  void _openAdjacentJuz(int juzNumber) {
    if (!mounted) return;
    _progressController?.saveProgress();
    context.replaceJuzReader(juzNumber);
  }

  @override
  Widget build(BuildContext context) {
    final isCurrentJuz = ref.watch(
      audioCenterProvider
          .select((audio) => audio.isCurrentJuz(widget.juz.number)),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefs = ReadingPreferences.fromStorage(_storage);
    final audioUiState = BottomAudioControls.stateIn(
      prefs.readerViewMode,
      ref.watch(audioCenterProvider.select((audio) => audio.uiState)),
    );

    final juzNumber = widget.juz.number;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) return;
        _progressController?.saveProgress();
        _savePlace();
      },
      child: ReaderScaffoldBody(
        isDark: isDark,
        topBar: ReaderTopBar(
          isDark: isDark,
          onBack: () => context.router.maybePop(),
          center: ReaderJuzTitleCenter(
            juzNumber: widget.juz.number,
            rangeSubtitle: _rangeText,
            ayahCount: widget.juz.ayahCount,
            isDark: isDark,
          ),
          onSettingsChanged: () {
            if (_progress.trackingMode != _progressController?.trackingMode) {
              context.replaceJuzReader(widget.juz.number);
              return;
            }

            ReaderSettingsRefresh.apply(
              isMounted: () => mounted,
              storage: _storage,
              playingIndex: () => viewModel.playingIndexNotifier.value,
              syncLayout: _syncReaderModeWithView,
              rebuild: () => setState(() {}),
              scrollToPlayingIndex: (i, {required animated}) => _showPosition(
                (verseIndex: i, isBismillah: false),
                animated: animated,
              ),
            );
          },
        ),
        body: _isLoading
            ? SurahLoader(
                title: context.l10n.juzLoadingTitle,
                subtitle: context.l10n.juzLoadingSubtitle,
              )
            : _hasError
                ? CustomErrorWidget(
                    title: context.l10n.juzErrorTitle,
                    message: '${context.l10n.juzErrorMessage} $_error',
                    icon: Icons.menu_book_outlined,
                    color: Colors.purple.shade700,
                    onRetry: _load,
                  )
                : Stack(
                    children: [
                      JuzReaderBody(
                        juzNumber: juzNumber,
                        entries: _entries,
                        viewModel: viewModel,
                        layout: _layout,
                        prefs: prefs,
                        audioUiState: audioUiState,
                        progressController: _progressController,
                        onPlayPressed: _onPlayPressed,
                        onPlayFrom: (index) =>
                            viewModel.playFrom(widget.juz, index),
                        onChanged: () {
                          if (mounted) setState(() {});
                        },
                        onPreviousJuz: juzNumber > 1
                            ? () => _openAdjacentJuz(juzNumber - 1)
                            : null,
                        onNextJuz: juzNumber < juzList.length
                            ? () => _openAdjacentJuz(juzNumber + 1)
                            : null,
                      ),
                      if (prefs.readerViewMode == QuranReaderViewMode.normal)
                        ReaderPinnedSurahHeader(
                            title: _currentStickySurahTitle),
                      BottomAudioControls(
                        uiState: audioUiState,
                        playingIndexListenable: viewModel.playingIndexNotifier,
                        titleBuilder: _titleForGlobalIndex,
                        isContextActive: isCurrentJuz,
                        onTogglePlayPause: () =>
                            viewModel.togglePlayPause(widget.juz),
                      ),
                    ],
                  ),
      ),
    );
  }
}
