import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_settings_refresh.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_scaffold_body.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_surah_title_center.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_top_bar.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_resume_banner.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/reading_place_repository.dart';
import 'package:hafiz_test/features/quran/data/reading_progress_repository.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/repeat_verses_sheet.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/surah_loader.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/surah_reader_body.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reading_progress_toast.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/shared/widgets/verse_picker_bottom_sheet.dart';

class QuranView extends ConsumerStatefulWidget {
  final Surah surah;
  final int? initialAyahNumber;

  const QuranView({super.key, required this.surah, this.initialAyahNumber});

  @override
  ConsumerState<QuranView> createState() => _QuranViewState();
}

class _QuranViewState extends ConsumerState<QuranView> {
  ProviderSubscription<QuranViewModel>? _viewModelSubscription;

  /// Cached in [initState]; do not [ref.read] from [dispose].
  late final QuranViewModel _viewModel;

  QuranViewModel get viewModel => _viewModel;

  final _storage = getIt<IStorageService>();
  late final ReadingProgressRepository _progress;
  late final ReadingPlaceRepository _places;
  late final AppLifecycleListener _lifecycle;

  /// Running while the reader hasn't been open long enough to count as reading.
  final _shortVisit = Timer(ReadingPlaceRepository.shortestVisit, () {});
  late final SettingsRepository _settings;

  bool _isAutoSwitching = false;
  ReadingProgressController? _progressController;
  int? _resumeAyah;
  String _trackingMode = 'smart';

  final _layout = ReaderAlternateLayoutCoordinator();

  void _syncReaderModeWithView() {
    final surahVm = viewModel.surah;
    if (surahVm == null) return;
    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.syncWithMode(
      mode: mode,
      playingIndex: viewModel.playingIndexNotifier.value,
      focusPageCount: surahVm.ayahs.length,
      mushafAyahs: surahVm.ayahs,
    );
  }

  void _onPlayingIndexChanged() {
    final idx = viewModel.playingIndexNotifier.value;
    if (idx == null) return;

    final surahVm = viewModel.surah;
    if (surahVm == null) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.followPlayingIndex(
      mode: mode,
      index: idx,
      focusPageCount: surahVm.ayahs.length,
      mushafAyahs: surahVm.ayahs,
      isMounted: () => mounted,
      onLayoutIndicesChanged: () => setState(() {}),
      onNormalMode: () => _scrollWithRetry(idx, animated: true),
    );
  }

  void _onBismillahChanged() {
    final surahVm = viewModel.surah;
    if (viewModel.currentBismillahNotifier.value == null || surahVm == null) {
      return;
    }

    _layout.followPlayingIndex(
      mode: ReadingPreferences.fromStorage(_storage).readerViewMode,
      index: 0,
      focusPageCount: surahVm.ayahs.length,
      mushafAyahs: surahVm.ayahs,
      isMounted: () => mounted,
      onLayoutIndicesChanged: () => setState(() {}),
      onNormalMode: viewModel.scrollToBismillah,
    );
  }

  void _scrollWithRetry(int idx, {required bool animated}) {
    // The scroll controller may not be attached yet (initial build / rebuild).
    if (!viewModel.itemScrollController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollWithRetry(idx, animated: animated);
      });

      return;
    }

    viewModel.scrollToVerse(idx, isAnimated: animated);
  }

  @override
  void initState() {
    super.initState();

    _viewModel = ref.read(quranReaderViewModelProvider(widget.surah.number));
    _progress = ref.read(readingProgressRepositoryProvider);
    _places = ref.read(readingPlaceRepositoryProvider);
    _lifecycle = AppLifecycleListener(onInactive: _savePlace);
    _settings = ref.read(settingsRepositoryProvider);

    _viewModelSubscription = ref.listenManual(
      quranReaderViewModelProvider(widget.surah.number),
      (_, __) {},
    );

    viewModel.initiateListeners();
    viewModel.playingIndexNotifier.addListener(_onPlayingIndexChanged);
    viewModel.currentBismillahNotifier.addListener(_onBismillahChanged);
    viewModel.initialize(widget.surah.number).then((_) {
      if (mounted) {
        _trackingMode = _progress.trackingMode;

        _progressController = ReadingProgressController(
          surahNumber: widget.surah.number,
          repository: _progress,
          onProgressSaved: _onProgressSaved,
          trackingMode: _trackingMode,
        );

        if (_trackingMode != 'off') {
          _resumeAyah = _progress.resumeAyah(widget.surah.number);
        }

        if (widget.initialAyahNumber != null) {
          final targetIdx = widget.initialAyahNumber! - 1;
          viewModel.playingIndexNotifier.value = targetIdx;
        }

        _syncReaderModeWithView();
        setState(() {});

        final layoutMode =
            ReadingPreferences.fromStorage(_storage).readerViewMode;
        if (layoutMode == QuranReaderViewMode.normal) {
          if (widget.initialAyahNumber != null) {
            final targetIdx = widget.initialAyahNumber! - 1;
            _scrollWithRetry(targetIdx, animated: true);
          } else {
            _onPlayingIndexChanged();
          }
        }

        final reciter = TarteelAudio.reciterForId(_settings.reciterId);
        if (reciter?.isSurahBySurah == true &&
            viewModel.audioCenter.uiState == AudioPlayerUiState.hidden) {
          viewModel.audioCenter.setUiState(AudioPlayerUiState.expanded);
        }
      }
    });
  }

  void _onProgressSaved(int upToAyahNumber) {
    if (!mounted) return;

    // Use a short delay via microtask to ensure we aren't in the middle of a build
    // but the context is still very much valid.
    Future.microtask(() {
      if (!mounted) return;
      setState(() {});
      _showPremiumToast(upToAyahNumber);
    });
  }

  void _showPremiumToast(int ayahNumber) {
    // The toast can outlive this reader, so Undo can't use its context or ref.
    final messenger = ScaffoldMessenger.of(context);
    final providers = ProviderScope.containerOf(context, listen: false);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: ReadingProgressToast(
          ayahNumber: ayahNumber,
          onUndo: () {
            _progressController?.undoLastSave();
            // Rebuilds the screens that show progress.
            providers.invalidate(readingProgressRepositoryProvider);
            messenger.hideCurrentSnackBar();
          },
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.fromLTRB(18, 0, 18, 40),
      ),
    );
  }

  void _onAudioCenterChanged() {
    if (!mounted) return;

    // Only auto-switch screens when AudioCenter is in reading mode and has
    // moved playback to a different surah (auto-advance at end of playlist).
    if (viewModel.audioCenter.playbackOwner != PlaybackOwner.reading) return;

    final currentSurahNumer = viewModel.audioCenter.currentSurahNumber;
    if (currentSurahNumer == null || currentSurahNumer == widget.surah.number) {
      return;
    }

    if (_isAutoSwitching) return;

    _isAutoSwitching = true;

    final nextSurah = findSurahByNumber(currentSurahNumer);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Leave [_isAutoSwitching] set: this reader is being replaced, and audio
      // ticks during the transition must not trigger a second replace.
      context.replaceSurahReader(nextSurah);
    });
  }

  /// Remembers the verse on screen for "Continue reading". Called when leaving
  /// the reader or the app, which may be closed from there.
  void _savePlace() {
    if (_shortVisit.isActive || viewModel.surah == null) return;

    final verse = _layout.verseOnScreen(
      mode: ReadingPreferences.fromStorage(_storage).readerViewMode,
      currentVerse: viewModel.playingIndexNotifier.value,
      listPositions: viewModel.itemPositionsListener.itemPositions.value,
      verseAtRow: viewModel.verseAtRow,
    );
    if (verse == null) return;

    _places.save(
      ReadingPlace(surahNumber: widget.surah.number, ayahNumber: verse + 1),
    );
  }

  @override
  void dispose() {
    _shortVisit.cancel();
    _lifecycle.dispose();
    _layout.dispose();
    _progressController?.dispose();
    viewModel.playingIndexNotifier.removeListener(_onPlayingIndexChanged);
    viewModel.currentBismillahNotifier.removeListener(_onBismillahChanged);
    _viewModelSubscription?.close();

    super.dispose();
  }

  void _openAdjacentSurah(int surahNumber) {
    _progressController?.saveProgress();
    final target = findSurahByNumber(surahNumber);
    context.replaceSurahReader(target);
  }

  void _showVersePicker() {
    final surahVm = viewModel.surah;
    if (surahVm == null) return;

    final idx = viewModel.playingIndexNotifier.value;
    final currentAyahNumber = (idx ?? 0) + 1;

    VersePickerBottomSheet.show(
      context,
      ayahs: surahVm.ayahs,
      currentAyahNumber: currentAyahNumber,
      subtitle: context.l10n.versePickerSubtitleRead,
      onVerseSelected: _jumpToVerse,
    );
  }

  Future<void> _repeatSelectedVerses(BuildContext context) async {
    final surahVm = viewModel.surah;
    if (surahVm == null || surahVm.isSurahLevelAudio) return;

    final picked = await RepeatVersesSheet.show(
      context,
      ayahs: surahVm.ayahs,
      initialAyahIndex: viewModel.playingIndexNotifier.value,
    );
    if (picked == null || !context.mounted) return;

    await viewModel.audioCenter.playRepeatingAyahs(
      surahVm,
      picked.start,
      picked.end,
    );
    if (!context.mounted) return;
    AppMessenger.showRepeatRangeToast(
        context, picked.start + 1, picked.end + 1);
  }

  void _jumpToVerse(int ayahIndex) {
    final surahVm = viewModel.surah;
    if (surahVm == null) return;
    if (ayahIndex < 0 || ayahIndex >= surahVm.ayahs.length) return;

    final fromAyah = (viewModel.playingIndexNotifier.value ?? 0) + 1;
    final toAyah = ayahIndex + 1;

    viewModel.playingIndexNotifier.value = ayahIndex;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    if (mode == QuranReaderViewMode.verseFocus) {
      final max = surahVm.ayahs.length - 1;
      final p = ayahIndex.clamp(0, max);
      final c = _layout.focusPageController;
      if (c != null && c.hasClients) {
        c.animateToPage(
          p,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
      setState(() => _layout.focusPageIndex = p);
    } else if (mode == QuranReaderViewMode.mushaf) {
      final slices = buildMushafSlicesForSurah(surahVm.ayahs);
      if (slices.isEmpty) return;
      final p = mushafSliceIndexForAyahIndex(slices, ayahIndex);
      final c = _layout.mushafPageController;
      if (c != null && c.hasClients) {
        c.animateToPage(
          p,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
      setState(() => _layout.mushafPageIndex = p);
    } else {
      _scrollWithRetry(ayahIndex, animated: true);
    }

    AnalyticsService.trackEvent('Reading Navigation', properties: {
      'action': 'jump',
      'from_ayah': fromAyah,
      'to_ayah': toAyah,
      'surah_name': surahVm.englishName,
    });
  }

  @override
  void setState(fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

  void _resumeReading(int ayahNumber) {
    final targetIdx = ayahNumber - 1;
    viewModel.playingIndexNotifier.value = targetIdx;
    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    if (mode == QuranReaderViewMode.verseFocus) {
      final max = viewModel.surah!.ayahs.length - 1;
      final p = targetIdx.clamp(0, max);
      _layout.focusPageController?.jumpToPage(p);
      setState(() => _layout.focusPageIndex = p);
    } else if (mode == QuranReaderViewMode.mushaf) {
      final slices = buildMushafSlicesForSurah(viewModel.surah!.ayahs);
      if (slices.isNotEmpty) {
        final p = mushafSliceIndexForAyahIndex(slices, targetIdx);
        _layout.mushafPageController?.jumpToPage(p);
        setState(() => _layout.mushafPageIndex = p);
      }
    } else if (mode == QuranReaderViewMode.normal) {
      _scrollWithRetry(targetIdx, animated: true);
    }
    _dismissResumeBanner();
  }

  void _dismissResumeBanner() {
    _progress.clearResumeAyah(widget.surah.number);
    setState(() => _resumeAyah = null);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(audioCenterProvider, (_, __) => _onAudioCenterChanged());
    final audioUiState = ref.watch(audioCenterProvider).uiState;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final readerPrefs = ReadingPreferences.fromStorage(_storage);
    final surahNumber = widget.surah.number;
    final surah = viewModel.surah;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) return;
        _progressController?.saveProgress();
        _savePlace();
        AnalyticsService.trackBackPress(fromScreen: 'Quran View');
      },
      child: ReaderScaffoldBody(
        isDark: isDark,
        topBar: ReaderTopBar(
          isDark: isDark,
          onBack: () => context.router.maybePop(),
          center: ReaderSurahTitleCenter(
            surah: widget.surah,
            isDark: isDark,
            onTap: _showVersePicker,
          ),
          storage: _storage,
          onSettingsChanged: () {
            if (!mounted) return;

            final nextMode = _progress.trackingMode;
            if (nextMode != _trackingMode) {
              context.replaceSurahReader(widget.surah);
              return;
            }

            viewModel
                .initialize(widget.surah.number, showLoading: false)
                .then((_) {
              ReaderSettingsRefresh.apply(
                isMounted: () => mounted,
                storage: _storage,
                playingIndex: () => viewModel.playingIndexNotifier.value,
                syncLayout: _syncReaderModeWithView,
                rebuild: () => setState(() {}),
                scrollToPlayingIndex: (i, {required animated}) =>
                    _scrollWithRetry(i, animated: animated),
              );
            });
          },
        ),
        body: viewModel.isLoading
            ? SurahLoader(
                title: context.l10n.surahLoadingTitle,
                subtitle: context.l10n.surahLoadingSubtitle,
              )
            : viewModel.hasError
                ? CustomErrorWidget(
                    title: context.l10n.quranViewErrorTitle,
                    message:
                        '${context.l10n.quranViewErrorMessage} ${viewModel.error}',
                    icon: Icons.menu_book_rounded,
                    color: Colors.green.shade700,
                    onRetry: () async {
                      setState(() {});
                      await viewModel.initialize(widget.surah.number);
                      setState(() {});
                    },
                  )
                : Stack(
                    children: [
                      Column(
                        children: [
                          if (_resumeAyah case final ayahNumber?)
                            ReaderResumeBanner(
                              ayahNumber: ayahNumber,
                              onContinue: () => _resumeReading(ayahNumber),
                              onDismiss: _dismissResumeBanner,
                            ),
                          Expanded(
                            child: surah == null
                                ? const SizedBox.shrink()
                                : SurahReaderBody(
                                    surah: surah,
                                    viewModel: viewModel,
                                    layout: _layout,
                                    prefs: readerPrefs,
                                    audioUiState: audioUiState,
                                    progressController: _progressController,
                                    onChanged: () => setState(() {}),
                                    onPreviousSurah: surahNumber > 1
                                        ? () =>
                                            _openAdjacentSurah(surahNumber - 1)
                                        : null,
                                    onNextSurah: surahNumber < 114
                                        ? () =>
                                            _openAdjacentSurah(surahNumber + 1)
                                        : null,
                                  ),
                          ),
                        ],
                      ),
                      BottomAudioControls(
                        playingIndexListenable: viewModel.playingIndexNotifier,
                        titleBuilder: (index) {
                          final surah = viewModel.surah;
                          if (surah == null) return '';

                          final ayahs = surah.ayahs;
                          final i = index;
                          final valid = i != null && i >= 0 && i < ayahs.length;
                          final current = valid ? ayahs[i] : null;

                          return current == null
                              ? surah.englishName
                              : '${surah.englishName}: ${current.numberInSurah}';
                        },
                        isContextActive: viewModel.surah == null
                            ? false
                            : viewModel.audioCenter
                                .isCurrentSurah(viewModel.surah!.number),
                        onRepeatSelectedVerses: viewModel.surah == null ||
                                viewModel.surah!.isSurahLevelAudio
                            ? null
                            : () => _repeatSelectedVerses(context),
                        onTogglePlayPause: viewModel.togglePlayPause,
                      ),
                    ],
                  ),
      ),
    );
  }
}
