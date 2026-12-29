import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/juz_reader_view_model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_alternate_layout_coordinator.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reader_settings_refresh.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_juz_title_center.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_pinned_surah_header.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_scaffold_body.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/reader_top_bar.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/surah_loader.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_share_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/ayah_card.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_adjacent_reader_nav_bar.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_mushaf_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_verse_focus_panel.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_focus_item.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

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
  late final SurahServices _surahServices;

  JuzReaderViewModel get viewModel => _viewModel;

  final _storage = getIt<IStorageService>();

  bool _isLoading = true;
  bool _hasError = false;
  String _error = '';

  double _speed = 1.5;

  final _layout = ReaderAlternateLayoutCoordinator();

  List<_JuzEntry> _entries = const [];
  List<int> _globalAyahIndexToEntryIndex = const [];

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

  List<VerseFocusItem> get _verseFocusItems {
    final out = <VerseFocusItem>[];
    for (final e in _entries) {
      if (e.type != _JuzEntryType.ayah) continue;
      final g = e.globalAyahIndex;
      final s = e.surah;
      final a = e.ayah;
      if (g == null || s == null || a == null) continue;
      out.add(
        VerseFocusItem(
          surah: s,
          ayah: a,
          displayArabic: e.displayText ?? a.text,
          playingIndex: g,
        ),
      );
    }
    return out;
  }

  List<Ayah> get _juzAyahsOrdered {
    final out = <Ayah>[];
    for (final e in _entries) {
      if (e.type == _JuzEntryType.ayah && e.ayah != null) {
        out.add(e.ayah!);
      }
    }
    return out;
  }

  List<MushafVerseLine> get _mushafLines {
    final out = <MushafVerseLine>[];
    for (final e in _entries) {
      if (e.type != _JuzEntryType.ayah) continue;
      final g = e.globalAyahIndex;
      final s = e.surah;
      final a = e.ayah;
      if (g == null || s == null || a == null) continue;
      out.add(
        MushafVerseLine(
          surah: s,
          ayah: a,
          displayArabic: e.displayText ?? a.text,
          playingIndex: g,
        ),
      );
    }
    return out;
  }

  void _syncReaderModeWithView() {
    if (_globalAyahIndexToEntryIndex.isEmpty) return;

    final items = _verseFocusItems;
    final ayahs = _juzAyahsOrdered;
    if (items.isEmpty || ayahs.isEmpty) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.syncWithMode(
      mode: mode,
      playingIndex: viewModel.playingIndexNotifier.value,
      focusPageCount: items.length,
      mushafAyahs: ayahs,
    );
  }

  void _onPlayingIndexChangedForReader() {
    final idx = viewModel.playingIndexNotifier.value;
    if (idx == null) return;

    final items = _verseFocusItems;
    final ayahs = _juzAyahsOrdered;
    if (items.isEmpty || ayahs.isEmpty) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    _layout.followPlayingIndex(
      mode: mode,
      index: idx,
      focusPageCount: items.length,
      mushafAyahs: ayahs,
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
      final entries = <_JuzEntry>[];
      final globalAyahIndexToEntryIndex = <int>[];

      var globalAyahIndex = 0;

      for (final range in widget.juz.surahRanges()) {
        final full = await _surahServices.getSurah(range.surahNumber);
        if (full.ayahs.isEmpty) continue;

        final endAyah = range.endAyah ?? full.numberOfAyahs;
        final startIndex = range.startAyah - 1;
        final endIndexInclusive = endAyah - 1;

        if (startIndex < 0 || endIndexInclusive < 0) continue;

        final clampedStart = startIndex.clamp(0, full.ayahs.length - 1);
        final clampedEnd = endIndexInclusive.clamp(0, full.ayahs.length - 1);
        if (clampedEnd < clampedStart) continue;

        final showBismillah =
            range.startAyah == 1 && Bismillah.shouldShow(range.surahNumber);

        entries.add(
          _JuzEntry.header(
            surahTitle: full.englishName,
          ),
        );

        if (showBismillah) {
          entries.add(const _JuzEntry.bismillah());
        }

        final ayahs = full.ayahs.sublist(clampedStart, clampedEnd + 1);
        for (int localIndex = 0; localIndex < ayahs.length; localIndex++) {
          final ayah = ayahs[localIndex];
          final displayText = (showBismillah && localIndex == 0)
              ? Bismillah.trimLeadingForDisplay(ayah.text)
              : ayah.text;

          globalAyahIndexToEntryIndex.add(entries.length);
          entries.add(
            _JuzEntry.ayah(
              globalAyahIndex: globalAyahIndex,
              surah: full,
              ayah: ayah,
              displayText: displayText,
            ),
          );
          globalAyahIndex++;
        }
      }

      setState(() {
        _entries = entries;
        _globalAyahIndexToEntryIndex = globalAyahIndexToEntryIndex;
        _currentStickySurahTitle =
            entries.isEmpty ? '' : _firstHeaderTitle(entries);
        _isLoading = false;
      });

      _syncReaderModeWithView();
      if (mounted) setState(() {});

      final reciterId = _storage.getReciterId();
      final reciter = TarteelAudio.reciterForId(reciterId);
      if (reciter?.isSurahBySurah == true &&
          _audioCenter.uiState == AudioPlayerUiState.hidden) {
        _audioCenter.setUiState(AudioPlayerUiState.expanded);
      }

      viewModel.setEntryIndexMap(_globalAyahIndexToEntryIndex);
      viewModel.itemPositionsListener.itemPositions
          .addListener(_onPositionsChanged);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        final refs = <JuzEntryRef>[];
        for (final entry in _entries) {
          if (entry.type != _JuzEntryType.ayah) continue;
          final g = entry.globalAyahIndex;
          final s = entry.surah;
          final a = entry.ayah;
          if (g == null || s == null || a == null) continue;
          refs.add(
            JuzEntryRef(
              globalAyahIndex: g,
              surahNumber: s.number,
              ayahNumberInSurah: a.numberInSurah,
              isAyah: true,
            ),
          );
        }

        final idx = viewModel.initialPlayingIndex(
          initialAyahIndex: widget.initialAyahIndex,
          initialSurahNumber: widget.initialSurahNumber,
          initialAyahNumber: widget.initialAyahNumber,
          entries: refs,
        );

        _setPlayingIndexAndScroll(idx, animated: false);
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _hasError = true;
        _error = e.toString();
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _viewModel = ref.read(juzReaderViewModelProvider(widget.juz.number));
    _audioCenter = ref.read(audioCenterProvider);
    _surahServices = ref.read(surahServicesProvider);

    _viewModelSubscription = ref.listenManual(
      juzReaderViewModelProvider(widget.juz.number),
      (_, __) {},
    );

    _viewModel.initiateListeners();
    _viewModel.playingIndexNotifier
        .addListener(_onPlayingIndexChangedForReader);
    _audioCenter.juzPlayingIndexNotifier.addListener(_onJuzAudioIndexChanged);
    _load();
  }

  @override
  void dispose() {
    _viewModel.playingIndexNotifier
        .removeListener(_onPlayingIndexChangedForReader);
    viewModel.itemPositionsListener.itemPositions
        .removeListener(_onPositionsChanged);
    _audioCenter.juzPlayingIndexNotifier
        .removeListener(_onJuzAudioIndexChanged);
    _viewModelSubscription?.close();
    _layout.dispose();
    super.dispose();
  }

  void _onJuzAudioIndexChanged() {
    if (!mounted) return;
    if (!_audioCenter.isCurrentJuz(widget.juz.number)) return;

    final idx = _audioCenter.juzPlayingIndexNotifier.value;
    _setPlayingIndexAndScroll(idx, animated: true);
  }

  void _setPlayingIndexAndScroll(int? idx, {required bool animated}) {
    if (idx == null) return;

    final layoutMode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    final scrollList = layoutMode == QuranReaderViewMode.normal;

    if (scrollList && !viewModel.itemScrollController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _setPlayingIndexAndScroll(idx, animated: animated);
      });
      return;
    }

    viewModel.scrollToGlobalIndex(
      idx,
      animated: animated,
      scrollList: scrollList,
    );
  }

  String _titleForGlobalIndex(int? globalIndex) {
    if (globalIndex == null) return 'Juz ${widget.juz.number}';
    if (globalIndex < 0 || globalIndex >= _globalAyahIndexToEntryIndex.length) {
      return 'Juz ${widget.juz.number}';
    }

    final entryIndex = _globalAyahIndexToEntryIndex[globalIndex];
    if (entryIndex < 0 || entryIndex >= _entries.length) {
      return 'Juz ${widget.juz.number}';
    }

    final entry = _entries[entryIndex];
    final surah = entry.surah;
    final ayah = entry.ayah;
    if (surah == null || ayah == null) return 'Juz ${widget.juz.number}';
    return '${surah.englishName}: ${ayah.numberInSurah}';
  }

  String _firstHeaderTitle(List<_JuzEntry> entries) {
    for (final e in entries) {
      if (e.type == _JuzEntryType.header) return e.surahTitle ?? '';
    }

    return '';
  }

  void _onPositionsChanged() {
    if (!mounted) return;
    final positions = viewModel.itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) return;

    final visible = positions.where((p) => p.itemTrailingEdge > 0).toList()
      ..sort((a, b) => a.itemLeadingEdge.compareTo(b.itemLeadingEdge));

    if (visible.isEmpty) return;
    final firstIndex = visible.first.index;

    String? nextTitle;
    for (int i = firstIndex; i >= 0; i--) {
      if (i >= _entries.length) continue;
      final e = _entries[i];
      if (e.type == _JuzEntryType.header) {
        nextTitle = e.surahTitle;
        break;
      }
    }

    if (nextTitle == null || nextTitle == _currentStickySurahTitle) return;
    setState(() => _currentStickySurahTitle = nextTitle!);
  }

  Future<void> _onPlayPressed(int globalIndex) async {
    await viewModel.onAyahPlayPressed(widget.juz, globalIndex);
  }

  void _openAdjacentJuz(int juzNumber) {
    if (!mounted) return;
    context.replaceJuzReader(juzNumber);
  }

  @override
  Widget build(BuildContext context) {
    final audioUiState = ref.watch(audioCenterProvider).uiState;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefs = ReadingPreferences.fromStorage(_storage);

    if (_isLoading) {
      return Scaffold(
        body: SurahLoader(
          title: context.l10n.juzLoadingTitle,
          subtitle: context.l10n.juzLoadingSubtitle,
        ),
      );
    }

    if (_hasError) {
      return Scaffold(
        body: CustomErrorWidget(
          title: context.l10n.juzErrorTitle,
          message: '${context.l10n.juzErrorMessage} $_error',
          icon: Icons.menu_book_outlined,
          color: Colors.purple.shade700,
          onRetry: _load,
        ),
      );
    }

    final readerViewMode = prefs.readerViewMode;

    return ReaderScaffoldBody(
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
        storage: _storage,
        onSettingsChanged: () {
          ReaderSettingsRefresh.apply(
            isMounted: () => mounted,
            storage: _storage,
            playingIndex: () => viewModel.playingIndexNotifier.value,
            syncLayout: _syncReaderModeWithView,
            rebuild: () => setState(() {}),
            scrollToPlayingIndex: (i, {required animated}) =>
                _setPlayingIndexAndScroll(i, animated: animated),
          );
        },
      ),
      body: Stack(
        children: [
          Builder(
            builder: (context) {
              final state = audioUiState;
              double bottomPadding = 20;
              if (state == AudioPlayerUiState.collapsed) {
                bottomPadding = 72;
              } else if (state == AudioPlayerUiState.expanded) {
                bottomPadding = 200;
              }

              final reciterId = _storage.getReciterId();
              final reciter = TarteelAudio.reciterForId(reciterId);
              final showPlayButton = reciter?.isVerseByVerse ?? true;

              final juzPrev = widget.juz.number > 1
                  ? () => _openAdjacentJuz(widget.juz.number - 1)
                  : null;
              final juzNext = widget.juz.number < juzList.length
                  ? () => _openAdjacentJuz(widget.juz.number + 1)
                  : null;
              final l10n = context.l10n;

              if (readerViewMode == QuranReaderViewMode.mushaf) {
                if (_layout.mushafPageController == null) {
                  return const Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                final lines = _mushafLines;
                final ayahs = _juzAyahsOrdered;
                final slices = buildMushafSlicesForSurah(ayahs);
                if (slices.isEmpty) {
                  return const SizedBox.shrink();
                }
                return QuranMushafPanel(
                  lines: lines,
                  slices: slices,
                  pageController: _layout.mushafPageController!,
                  prefs: prefs,
                  onPageChanged: (i) =>
                      setState(() => _layout.mushafPageIndex = i),
                  playingIndexNotifier: viewModel.playingIndexNotifier,
                  dark: isDark,
                  contentBottomInset: BottomAudioControls.readerBottomClearance(
                    context,
                    state,
                  ),
                  showSurahBoundaries: true,
                  onPreviousNav: juzPrev,
                  previousNavLabel:
                      juzPrev != null ? l10n.quranReadPreviousJuz : null,
                  onNextNav: juzNext,
                  nextNavLabel: juzNext != null ? l10n.quranReadNextJuz : null,
                );
              }

              if (readerViewMode == QuranReaderViewMode.verseFocus) {
                if (_layout.focusPageController == null) {
                  return const Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }
                return QuranVerseFocusPanel(
                  items: _verseFocusItems,
                  pageController: _layout.focusPageController!,
                  prefs: prefs,
                  onPageChanged: (i) =>
                      setState(() => _layout.focusPageIndex = i),
                  onControlPressed: (i) => _onPlayPressed(i),
                  playingIndexNotifier: viewModel.playingIndexNotifier,
                  isPlayingNotifier: viewModel.isPlayingNotifier,
                  audioCenter: _audioCenter,
                  dark: isDark,
                  bottomPadding: bottomPadding,
                  onBookmarkUpdated: () => setState(() {}),
                  loadingMatchJuzNumber: widget.juz.number,
                  bookmarkViewContext: BookmarkViewContext.juz,
                  juzNumber: widget.juz.number,
                  onPreviousNav: juzPrev,
                  previousNavLabel:
                      juzPrev != null ? l10n.quranReadPreviousJuz : null,
                  onNextNav: juzNext,
                  nextNavLabel: juzNext != null ? l10n.quranReadNextJuz : null,
                );
              }

              return ScrollablePositionedList.separated(
                padding: EdgeInsets.only(
                  top: readerViewMode == QuranReaderViewMode.normal ? 54 : 0,
                  bottom: bottomPadding,
                ),
                itemCount: _entries.length + 1,
                itemScrollController: viewModel.itemScrollController,
                itemPositionsListener: viewModel.itemPositionsListener,
                itemBuilder: (context, index) {
                  if (index == _entries.length) {
                    return QuranAdjacentReaderNavBar(
                      onPrevious: juzPrev,
                      previousLabel:
                          juzPrev != null ? l10n.quranReadPreviousJuz : null,
                      onNext: juzNext,
                      nextLabel: juzNext != null ? l10n.quranReadNextJuz : null,
                    );
                  }

                  final entry = _entries[index];

                  switch (entry.type) {
                    case _JuzEntryType.header:
                      return _SurahMarker(title: entry.surahTitle ?? '');
                    case _JuzEntryType.bismillah:
                      return Padding(
                        key: const ValueKey('bismillah'),
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                        child: Text(
                          Bismillah.glyph,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: GoogleFonts.amiri(
                            fontSize: 24,
                            height: 2,
                            color:
                                isDark ? Colors.white : const Color(0xFF111827),
                          ),
                        ),
                      );
                    case _JuzEntryType.ayah:
                      final globalIndex = entry.globalAyahIndex ?? 0;
                      final isEven = globalIndex % 2 == 0;
                      final ayah = entry.ayah;

                      if (ayah == null) {
                        return const SizedBox.shrink();
                      }

                      final isBookmarked = _storage.isBookmarked(
                          ayah.surah?.number ?? 0, ayah.numberInSurah);

                      return AyahCard(
                        key: ValueKey(
                            'ayah_${ayah.surah?.number}_${ayah.numberInSurah}_${prefs.arabicFontSize}_${prefs.arabicFontFamily}'),
                        index: globalIndex,
                        ayah: ayah.copyWith(
                          text: entry.displayText ?? ayah.text,
                        ),
                        playingIndexNotifier: viewModel.playingIndexNotifier,
                        isPlayingNotifier: viewModel.isPlayingNotifier,
                        audioCenter: _audioCenter,
                        loadingMatchJuzNumber: widget.juz.number,
                        prefs: prefs,
                        backgroundColor: isDark
                            ? (isEven
                                ? const Color(0xFF101010)
                                : const Color(0xFF0E0E0E))
                            : (isEven
                                ? const Color(0xFFFCFCFC)
                                : const Color(0xFFF2F2F2)),
                        showPlayButton: showPlayButton,
                        onPlayPressed: _onPlayPressed,
                        isBookmarked: isBookmarked,
                        onBookmark: (idx) async {
                          if (isBookmarked) {
                            await _storage.removeBookmark(
                                ayah.surah?.number ?? 0, ayah.numberInSurah);
                          } else {
                            final entry =
                                _entries[_globalAyahIndexToEntryIndex[idx]];
                            final selectedAyah = entry.ayah!;
                            final selectedSurah = entry.surah!;

                            await _storage.addBookmark(Bookmark(
                              surah: selectedSurah,
                              ayah: selectedAyah,
                              juzNumber: widget.juz.number,
                              viewContext: BookmarkViewContext.juz,
                              timestamp: DateTime.now(),
                            ));
                          }
                          if (mounted) setState(() {});
                        },
                        onShare: () {
                          final s = entry.surah;
                          if (s == null) return;
                          VerseShareController.shareVerse(
                            context: context,
                            surah: s,
                            ayah: ayah,
                            displayArabic: entry.displayText ?? ayah.text,
                          );
                        },
                        verseShareTooltip: context.l10n.verseShareTooltip,
                      );
                  }
                },
                separatorBuilder: (_, __) => const SizedBox(height: 2),
              );
            },
          ),
          if (readerViewMode == QuranReaderViewMode.normal)
            ReaderPinnedSurahHeader(title: _currentStickySurahTitle),
          BottomAudioControls(
            playingIndexListenable: viewModel.playingIndexNotifier,
            titleBuilder: _titleForGlobalIndex,
            isContextActive: _audioCenter.isCurrentJuz(widget.juz.number),
            speed: _speed,
            onSpeedChanged: (nextSpeed) async {
              _speed = nextSpeed;
              await _audioCenter.audioPlayer.setSpeed(_speed);
              setState(() {});
            },
            onTogglePlayPause: () async {
              await _audioCenter.toggleJuz(widget.juz);
            },
          ),
        ],
      ),
    );
  }
}

enum _JuzEntryType { header, bismillah, ayah }

class _JuzEntry {
  final _JuzEntryType type;
  final String? surahTitle;
  final int? globalAyahIndex;
  final Surah? surah;
  final Ayah? ayah;
  final String? displayText;

  const _JuzEntry._({
    required this.type,
    this.surahTitle,
    this.globalAyahIndex,
    this.surah,
    this.ayah,
    this.displayText,
  });

  const _JuzEntry.header({required String surahTitle})
      : this._(type: _JuzEntryType.header, surahTitle: surahTitle);

  const _JuzEntry.bismillah() : this._(type: _JuzEntryType.bismillah);

  const _JuzEntry.ayah({
    required int globalAyahIndex,
    required Surah surah,
    required Ayah ayah,
    required String displayText,
  }) : this._(
          type: _JuzEntryType.ayah,
          globalAyahIndex: globalAyahIndex,
          surah: surah,
          ayah: ayah,
          displayText: displayText,
        );
}

class _SurahMarker extends StatelessWidget {
  final String title;

  const _SurahMarker({required this.title});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color:
                    isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
