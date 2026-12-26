import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/providers/reader_service_providers.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/locator.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/juz.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/quran/surah_loader.dart';
import 'package:hafiz_test/quran/share/verse_share_controller.dart';
import 'package:hafiz_test/quran/widgets/ayah_card.dart';
import 'package:hafiz_test/quran/widgets/bottom_audio_controls.dart';
import 'package:hafiz_test/quran/widgets/error.dart';
import 'package:hafiz_test/quran/widgets/quran_adjacent_reader_nav_bar.dart';
import 'package:hafiz_test/quran/widgets/quran_settings_button.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/quran/focus_read/mushaf_surah_layout.dart';
import 'package:hafiz_test/quran/focus_read/quran_mushaf_panel.dart';
import 'package:hafiz_test/quran/focus_read/quran_verse_focus_panel.dart';
import 'package:hafiz_test/quran/focus_read/verse_focus_item.dart';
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
  final _storage = getIt<IStorageService>();

  SurahServices get _surahServices => ref.read(surahServicesProvider);

  AudioCenter get _audioCenter => ref.read(audioCenterProvider);

  bool _isLoading = true;
  bool _hasError = false;
  String _error = '';

  final _playingIndexNotifier = ValueNotifier<int?>(null);
  final _isPlayingNotifier = ValueNotifier<bool>(false);

  double _speed = 1.5;

  PageController? _focusPageController;
  int _focusPageIndex = 0;

  PageController? _mushafPageController;
  int _mushafPageIndex = 0;

  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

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

  void _disposeFocusController() {
    _focusPageController?.dispose();
    _focusPageController = null;
  }

  void _disposeMushafController() {
    _mushafPageController?.dispose();
    _mushafPageController = null;
  }

  void _ensureFocusController(int initialPage) {
    final items = _verseFocusItems;
    if (items.isEmpty) return;
    final max = items.length - 1;
    final p = initialPage.clamp(0, max);
    _focusPageController?.dispose();
    _focusPageController = PageController(initialPage: p);
    _focusPageIndex = p;
  }

  void _ensureMushafController(int initialSliceIndex) {
    final ayahs = _juzAyahsOrdered;
    final slices = buildMushafSlicesForSurah(ayahs);
    if (slices.isEmpty) return;
    final max = slices.length - 1;
    final p = initialSliceIndex.clamp(0, max);
    _mushafPageController?.dispose();
    _mushafPageController = PageController(initialPage: p);
    _mushafPageIndex = p;
  }

  void _syncReaderModeWithView() {
    if (_globalAyahIndexToEntryIndex.isEmpty) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    final items = _verseFocusItems;
    final ayahs = _juzAyahsOrdered;
    if (items.isEmpty || ayahs.isEmpty) return;

    if (mode == QuranReaderViewMode.verseFocus) {
      _disposeMushafController();
      final idx = _playingIndexNotifier.value ?? _focusPageIndex;
      _ensureFocusController(idx);
      return;
    }

    if (mode == QuranReaderViewMode.mushaf) {
      _disposeFocusController();
      final slices = buildMushafSlicesForSurah(ayahs);
      if (slices.isEmpty) return;
      final int ayahIdx;
      if (_playingIndexNotifier.value != null) {
        ayahIdx =
            _playingIndexNotifier.value!.clamp(0, ayahs.length - 1);
      } else if (_mushafPageIndex >= 0 &&
          _mushafPageIndex < slices.length) {
        ayahIdx = slices[_mushafPageIndex].ayahIndices.first;
      } else {
        ayahIdx = 0;
      }
      final sliceIdx = mushafSliceIndexForAyahIndex(slices, ayahIdx);
      _ensureMushafController(sliceIdx);
      return;
    }

    _disposeFocusController();
    _disposeMushafController();
  }

  void _onPlayingIndexChangedForReader() {
    final idx = _playingIndexNotifier.value;
    if (idx == null) return;

    final mode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    if (mode == QuranReaderViewMode.verseFocus) {
      final items = _verseFocusItems;
      if (items.isEmpty) return;
      final max = items.length - 1;
      final p = idx.clamp(0, max);
      void animate() {
        final c = _focusPageController;
        if (c != null && c.hasClients) {
          c.animateToPage(
            p,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      }

      animate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        animate();
      });
      setState(() => _focusPageIndex = p);
      return;
    }

    if (mode == QuranReaderViewMode.mushaf) {
      final ayahs = _juzAyahsOrdered;
      if (ayahs.isEmpty) return;
      final slices = buildMushafSlicesForSurah(ayahs);
      if (slices.isEmpty) return;
      final p = mushafSliceIndexForAyahIndex(
        slices,
        idx.clamp(0, ayahs.length - 1),
      );
      void animate() {
        final c = _mushafPageController;
        if (c != null && c.hasClients) {
          c.animateToPage(
            p,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      }

      animate();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        animate();
      });
      setState(() => _mushafPageIndex = p);
    }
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

      _itemPositionsListener.itemPositions.addListener(_onPositionsChanged);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Scroll to the currently playing ayah if we're in the right juz.
        if (!mounted) return;

        int? idx = widget.initialAyahIndex;

        if (idx == null &&
            widget.initialSurahNumber != null &&
            widget.initialAyahNumber != null) {
          // Find the global index for the target surah/ayah
          for (final entry in _entries) {
            if (entry.type == _JuzEntryType.ayah &&
                entry.surah?.number == widget.initialSurahNumber &&
                entry.ayah?.numberInSurah == widget.initialAyahNumber) {
              idx = entry.globalAyahIndex;
              break;
            }
          }
        }

        if (idx == null && _audioCenter.isCurrentJuz(widget.juz.number)) {
          idx = _audioCenter.juzPlayingIndexNotifier.value ??
              _audioCenter.audioPlayer.currentIndex;
        }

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
    _playingIndexNotifier.addListener(_onPlayingIndexChangedForReader);
    _load();

    _audioCenter.juzPlayingIndexNotifier.addListener(_onJuzAudioIndexChanged);
  }

  @override
  void dispose() {
    _playingIndexNotifier.removeListener(_onPlayingIndexChangedForReader);
    _itemPositionsListener.itemPositions.removeListener(_onPositionsChanged);
    _audioCenter.juzPlayingIndexNotifier
        .removeListener(_onJuzAudioIndexChanged);
    _disposeFocusController();
    _disposeMushafController();
    _playingIndexNotifier.dispose();
    _isPlayingNotifier.dispose();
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
    if (_globalAyahIndexToEntryIndex.isEmpty) return;
    if (idx < 0 || idx >= _globalAyahIndexToEntryIndex.length) return;

    final entryIndex = _globalAyahIndexToEntryIndex[idx];
    _playingIndexNotifier.value = idx;

    final layoutMode = ReadingPreferences.fromStorage(_storage).readerViewMode;
    if (layoutMode != QuranReaderViewMode.normal) {
      return;
    }

    if (!_itemScrollController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (!_itemScrollController.isAttached) return;
        _setPlayingIndexAndScroll(idx, animated: animated);
      });
      return;
    }

    if (animated) {
      _itemScrollController.scrollTo(
        index: entryIndex,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        alignment: 0.10,
      );
    } else {
      _itemScrollController.jumpTo(index: entryIndex, alignment: 0.10);
    }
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
    final positions = _itemPositionsListener.itemPositions.value;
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
    if (globalIndex < 0) return;

    final current = _playingIndexNotifier.value;
    final audioPlayer = _audioCenter.audioPlayer;

    // If the tapped ayah is already selected, toggle pause/play.
    if (current == globalIndex &&
        _audioCenter.playbackOwner == PlaybackOwner.juz) {
      if (audioPlayer.playing) {
        await audioPlayer.pause();
        _isPlayingNotifier.value = false;
      } else {
        await audioPlayer.play();
        _isPlayingNotifier.value = true;
      }
      return;
    }

    _playingIndexNotifier.value = globalIndex;

    if (globalIndex < 0 || globalIndex >= _globalAyahIndexToEntryIndex.length) {
      return;
    }

    // Start (or seek within) the Juz playlist from the tapped verse so playback
    // continues to the next verses within the Juz.
    _isPlayingNotifier.value = true;
    await _audioCenter.toggleJuz(widget.juz, startIndex: globalIndex);
  }

  void _openAdjacentJuz(int juzNumber) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => JuzQuranView(juz: findJuzByNumber(juzNumber)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).scaffoldBackgroundColor
          : const Color(0xFFF9FAFB),
      body: Column(
        children: [
          Container(
            color: isDark ? const Color(0xFF1D353B) : const Color(0xFF78B7C6),
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 54,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1A1A1A)
                                : Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF111827),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Juz ${widget.juz.number}',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                height: 1.15,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '$_rangeText · ${context.l10n.testVersesCount(widget.juz.ayahCount)}',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                height: 1.15,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.75)
                                    : const Color(0xFF111827)
                                        .withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    QuranSettingsButton(
                      storage: _storage,
                      isDark: isDark,
                      onChanged: () {
                        if (!mounted) return;
                        _syncReaderModeWithView();
                        setState(() {});
                        final layout =
                            ReadingPreferences.fromStorage(_storage)
                                .readerViewMode;
                        if (layout == QuranReaderViewMode.normal) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            final i = _playingIndexNotifier.value;
                            if (i != null) {
                              _setPlayingIndexAndScroll(i, animated: false);
                            }
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                ListenableBuilder(
                  listenable: _audioCenter,
                  builder: (context, _) {
                    final state = _audioCenter.uiState;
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
                      if (_mushafPageController == null) {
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
                        pageController: _mushafPageController!,
                        prefs: prefs,
                        onPageChanged: (i) =>
                            setState(() => _mushafPageIndex = i),
                        playingIndexNotifier: _playingIndexNotifier,
                        dark: isDark,
                        contentBottomInset:
                            BottomAudioControls.readerBottomClearance(
                          context,
                          state,
                        ),
                        showSurahBoundaries: true,
                        onPreviousNav: juzPrev,
                        previousNavLabel: juzPrev != null
                            ? l10n.quranReadPreviousJuz
                            : null,
                        onNextNav: juzNext,
                        nextNavLabel:
                            juzNext != null ? l10n.quranReadNextJuz : null,
                      );
                    }

                    if (readerViewMode == QuranReaderViewMode.verseFocus) {
                      if (_focusPageController == null) {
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
                        pageController: _focusPageController!,
                        prefs: prefs,
                        onPageChanged: (i) =>
                            setState(() => _focusPageIndex = i),
                        onControlPressed: (i) => _onPlayPressed(i),
                        playingIndexNotifier: _playingIndexNotifier,
                        isPlayingNotifier: _isPlayingNotifier,
                        audioCenter: _audioCenter,
                        dark: isDark,
                        bottomPadding: bottomPadding,
                        onBookmarkUpdated: () => setState(() {}),
                        loadingMatchJuzNumber: widget.juz.number,
                        bookmarkViewContext: BookmarkViewContext.juz,
                        juzNumber: widget.juz.number,
                        onPreviousNav: juzPrev,
                        previousNavLabel: juzPrev != null
                            ? l10n.quranReadPreviousJuz
                            : null,
                        onNextNav: juzNext,
                        nextNavLabel:
                            juzNext != null ? l10n.quranReadNextJuz : null,
                      );
                    }

                    return ScrollablePositionedList.separated(
                      padding: EdgeInsets.only(
                        top: readerViewMode == QuranReaderViewMode.normal
                            ? 54
                            : 0,
                        bottom: bottomPadding,
                      ),
                      itemCount: _entries.length + 1,
                      itemScrollController: _itemScrollController,
                      itemPositionsListener: _itemPositionsListener,
                      itemBuilder: (context, index) {
                        if (index == _entries.length) {
                          return QuranAdjacentReaderNavBar(
                            onPrevious: juzPrev,
                            previousLabel: juzPrev != null
                                ? l10n.quranReadPreviousJuz
                                : null,
                            onNext: juzNext,
                            nextLabel: juzNext != null
                                ? l10n.quranReadNextJuz
                                : null,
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
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF111827),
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
                              playingIndexNotifier: _playingIndexNotifier,
                              isPlayingNotifier: _isPlayingNotifier,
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
                                      ayah.surah?.number ?? 0,
                                      ayah.numberInSurah);
                                } else {
                                  final entry = _entries[
                                      _globalAyahIndexToEntryIndex[idx]];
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
                                  displayArabic:
                                      entry.displayText ?? ayah.text,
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
                  _PinnedHeader(title: _currentStickySurahTitle),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: ListenableBuilder(
                    listenable: _audioCenter,
                    builder: (context, _) {
                      return BottomAudioControls(
                        playingIndexListenable: _playingIndexNotifier,
                        titleBuilder: _titleForGlobalIndex,
                        audioCenter: _audioCenter,
                        audioPlayer: _audioCenter.audioPlayer,
                        isContextActive:
                            _audioCenter.isCurrentJuz(widget.juz.number),
                        speed: _speed,
                        onSpeedChanged: (nextSpeed) async {
                          _speed = nextSpeed;
                          await _audioCenter.audioPlayer.setSpeed(_speed);
                          setState(() {});
                        },
                        onTogglePlayPause: () async {
                          await _audioCenter.toggleJuz(widget.juz);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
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

class _PinnedHeader extends StatelessWidget {
  final String title;

  const _PinnedHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 44,
        color: isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : const Color(0xFFF9FAFB),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) {
              return FadeTransition(opacity: animation, child: child);
            },
            child: Text(
              title,
              key: ValueKey(title),
              style: GoogleFonts.cairo(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
