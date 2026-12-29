import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_settings_refresh.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_scaffold_body.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_surah_title_center.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_top_bar.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/locator.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_verse_focus_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_focus_item.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/repeat_verses_sheet.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/quran_viewmodel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/surah_loader.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/widget/verse_picker_bottom_sheet.dart';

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

  double _speed = 1.5;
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

    _viewModelSubscription = ref.listenManual(
      quranReaderViewModelProvider(widget.surah.number),
      (_, __) {},
    );

    viewModel.initiateListeners();
    viewModel.playingIndexNotifier.addListener(_onPlayingIndexChanged);
    viewModel.initialize(widget.surah.number).then((_) {
      if (mounted) {
        _trackingMode = _storage.getProgressTrackingMode();

        _progressController = ReadingProgressController(
          surahNumber: widget.surah.number,
          storageService: _storage,
          onProgressSaved: _onProgressSaved,
          trackingMode: _trackingMode,
        );

        if (_trackingMode != 'off') {
          _resumeAyah = _storage.getSurahGap(widget.surah.number);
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

        final reciterId = _storage.getReciterId();
        final reciter = TarteelAudio.reciterForId(reciterId);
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
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF1D353B),
                const Color(0xFF1D353B).withValues(alpha: 0.8),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF78B7C6).withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFF78B7C6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.markReadSuccessTitle,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF78B7C6),
                        height: 1.2,
                      ),
                    ),
                    Text(
                      context.l10n.markReadProgressUpdated(ayahNumber),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  _progressController?.undoMarkAsRead();
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  if (mounted) setState(() {});
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF78B7C6),
                  visualDensity: VisualDensity.compact,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                ),
                child: Text(
                  context.l10n.undo,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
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

  @override
  void dispose() {
    _layout.dispose();
    _progressController?.dispose();
    viewModel.playingIndexNotifier.removeListener(_onPlayingIndexChanged);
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

  @override
  Widget build(BuildContext context) {
    ref.listen(audioCenterProvider, (_, __) => _onAudioCenterChanged());
    final audioUiState = ref.watch(audioCenterProvider).uiState;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final readerPrefs = ReadingPreferences.fromStorage(_storage);
    final readerViewMode = readerPrefs.readerViewMode;

    if (viewModel.isLoading) {
      return Scaffold(
        body: SurahLoader(
          title: context.l10n.surahLoadingTitle,
          subtitle: context.l10n.surahLoadingSubtitle,
        ),
      );
    }

    if (viewModel.hasError) {
      return Scaffold(
        body: CustomErrorWidget(
          title: context.l10n.quranViewErrorTitle,
          message: '${context.l10n.quranViewErrorMessage} ${viewModel.error}',
          icon: Icons.menu_book_rounded,
          color: Colors.green.shade700,
          onRetry: () async {
            setState(() {});
            await viewModel.initialize(widget.surah.number);
            setState(() {});
          },
        ),
      );
    }

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) return;
        _progressController?.saveProgress();
        AnalyticsService.trackBackPress(fromScreen: 'Quran View');
      },
      child: ReaderScaffoldBody(
        isDark: isDark,
        topBar: ReaderTopBar(
          isDark: isDark,
          onBack: () => context.router.maybePop(),
          center: viewModel.surah == null
              ? const SizedBox.shrink()
              : ReaderSurahTitleCenter(
                  surah: viewModel.surah!,
                  isDark: isDark,
                  onTap: _showVersePicker,
                ),
          storage: _storage,
          onSettingsChanged: () {
            if (!mounted) return;

            final nextMode = _storage.getProgressTrackingMode();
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
        body: Stack(
          children: [
            Column(
              children: [
                if (_resumeAyah != null) _buildResumeBanner(),
                Expanded(
                  child: viewModel.surah == null
                      ? const SizedBox.shrink()
                      : Builder(
                          builder: (context) {
                            final state = audioUiState;
                            double bottomPadding = 20;
                            if (state == AudioPlayerUiState.collapsed) {
                              bottomPadding = 72;
                            } else if (state == AudioPlayerUiState.expanded) {
                              bottomPadding = 200;
                            }

                            final onPrevSurah = widget.surah.number > 1
                                ? () => _openAdjacentSurah(
                                      widget.surah.number - 1,
                                    )
                                : null;
                            final onNextSurah = widget.surah.number < 114
                                ? () => _openAdjacentSurah(
                                      widget.surah.number + 1,
                                    )
                                : null;
                            final l10n = context.l10n;

                            if (readerViewMode == QuranReaderViewMode.mushaf) {
                              if (_layout.mushafPageController == null) {
                                return const Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                );
                              }
                              final s = viewModel.surah!;
                              final showBi = viewModel.shouldShowBismillah(
                                s.number,
                              );
                              final mushafLines = mushafLinesForSurah(
                                s,
                                showBismillah: showBi,
                              );
                              final slices = buildMushafSlicesForSurah(s.ayahs);
                              if (slices.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return QuranMushafPanel(
                                lines: mushafLines,
                                slices: slices,
                                pageController: _layout.mushafPageController!,
                                prefs: readerPrefs,
                                onPageChanged: (i) => setState(
                                  () => _layout.mushafPageIndex = i,
                                ),
                                playingIndexNotifier:
                                    viewModel.playingIndexNotifier,
                                dark: isDark,
                                contentBottomInset:
                                    BottomAudioControls.readerBottomClearance(
                                  context,
                                  state,
                                ),
                                readingProgressController: _progressController,
                                onPreviousNav: onPrevSurah,
                                previousNavLabel: onPrevSurah != null
                                    ? l10n.quranReadPreviousSurah
                                    : null,
                                onNextNav: onNextSurah,
                                nextNavLabel: onNextSurah != null
                                    ? l10n.quranReadNextSurah
                                    : null,
                              );
                            }

                            if (readerViewMode ==
                                QuranReaderViewMode.verseFocus) {
                              if (_layout.focusPageController == null) {
                                return const Center(
                                  child: SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                );
                              }
                              final s = viewModel.surah!;
                              final focusItems = verseFocusItemsForSurah(
                                s,
                                showBismillah: viewModel.shouldShowBismillah(
                                  s.number,
                                ),
                              );
                              return QuranVerseFocusPanel(
                                items: focusItems,
                                pageController: _layout.focusPageController!,
                                prefs: readerPrefs,
                                onPageChanged: (i) => setState(
                                  () => _layout.focusPageIndex = i,
                                ),
                                onControlPressed:
                                    viewModel.onAyahControlPressed,
                                playingIndexNotifier:
                                    viewModel.playingIndexNotifier,
                                isPlayingNotifier: viewModel.isPlayingNotifier,
                                audioCenter: viewModel.audioCenter,
                                dark: isDark,
                                bottomPadding: bottomPadding,
                                readingProgressController: _progressController,
                                onBookmarkUpdated: () => setState(() {}),
                                loadingMatchSurahNumber: s.number,
                                onPreviousNav: onPrevSurah,
                                previousNavLabel: onPrevSurah != null
                                    ? l10n.quranReadPreviousSurah
                                    : null,
                                onNextNav: onNextSurah,
                                nextNavLabel: onNextSurah != null
                                    ? l10n.quranReadNextSurah
                                    : null,
                              );
                            }

                            return QuranAyahList(
                              surah: viewModel.surah!,
                              showBismillah: viewModel.shouldShowBismillah(
                                viewModel.surah?.number,
                              ),
                              playingIndexNotifier:
                                  viewModel.playingIndexNotifier,
                              isPlayingNotifier: viewModel.isPlayingNotifier,
                              audioCenter: viewModel.audioCenter,
                              scrollController: viewModel.itemScrollController,
                              itemPositionsListener:
                                  viewModel.itemPositionsListener,
                              onControlPressed: viewModel.onAyahControlPressed,
                              onBookmarkUpdated: () => setState(() {}),
                              readingProgressController: _progressController,
                              bottomPadding: bottomPadding,
                              onPreviousSurah: onPrevSurah,
                              onNextSurah: onNextSurah,
                            );
                          },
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
              speed: _speed,
              onRepeatSelectedVerses:
                  viewModel.surah == null || viewModel.surah!.isSurahLevelAudio
                      ? null
                      : () => _repeatSelectedVerses(context),
              onSpeedChanged: (nextSpeed) async {
                _speed = nextSpeed;
                await viewModel.audioPlayer.setSpeed(_speed);
                setState(() {});
              },
              onTogglePlayPause: viewModel.togglePlayPause,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumeBanner() {
    final cardBg = DashboardPalette.cardTeal(context);
    final primaryText = DashboardPalette.primaryText(context);

    return Container(
      width: double.infinity,
      color: cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.history_edu_rounded,
              size: 20, color: primaryText.withValues(alpha: 0.7)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.quranResumeReadingPrompt(_resumeAyah!),
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: primaryText,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              final targetIdx = _resumeAyah! - 1;
              viewModel.playingIndexNotifier.value = targetIdx;
              final mode =
                  ReadingPreferences.fromStorage(_storage).readerViewMode;
              if (mode == QuranReaderViewMode.verseFocus) {
                final max = viewModel.surah!.ayahs.length - 1;
                final p = targetIdx.clamp(0, max);
                _layout.focusPageController?.jumpToPage(p);
                setState(() => _layout.focusPageIndex = p);
              } else if (mode == QuranReaderViewMode.mushaf) {
                final slices =
                    buildMushafSlicesForSurah(viewModel.surah!.ayahs);
                if (slices.isNotEmpty) {
                  final p = mushafSliceIndexForAyahIndex(slices, targetIdx);
                  _layout.mushafPageController?.jumpToPage(p);
                  setState(() => _layout.mushafPageIndex = p);
                }
              } else if (mode == QuranReaderViewMode.normal) {
                _scrollWithRetry(targetIdx, animated: true);
              }
              _storage.setSurahGap(widget.surah.number, null);
              setState(() => _resumeAyah = null);
            },
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: const Color(0xFF78B7C6),
            ),
            child: Text(context.l10n.lastReadContinueButton),
          ),
          IconButton(
            onPressed: () {
              _storage.setSurahGap(widget.surah.number, null);
              setState(() => _resumeAyah = null);
            },
            icon: Icon(Icons.close_rounded,
                size: 18, color: primaryText.withValues(alpha: 0.4)),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
