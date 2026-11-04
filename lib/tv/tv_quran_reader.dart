import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/locator.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/quran/quran_viewmodel.dart';
import 'package:hafiz_test/quran/reading_progress_controller.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/services/surah.services.dart';
import 'package:hafiz_test/tv/tv_reading_position.dart';
import 'package:hafiz_test/tv/tv_theme.dart';
import 'package:hafiz_test/tv/widgets/tv_focusable.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/quran_arabic_display.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Arabic size for the TV reader, kept apart from the phone setting because
/// it is read from across the room.
class TvFontSize {
  static const String key = 'tv_arabic_font_size_v1';
  static const double min = 28;
  static const double max = 72;
  static const double step = 4;
  static const double initial = 44;

  static double load(IStorageService storage) {
    final v = double.tryParse(storage.getString(key) ?? '') ?? initial;
    return v.clamp(min, max).toDouble();
  }

  static Future<void> save(IStorageService storage, double value) =>
      storage.setString(key, value.clamp(min, max).toString());
}

/// Landscape Quran reader driven entirely by the remote. The verse list is a
/// single focus target with a cursor (Up/Down moves, OK plays from the verse);
/// Left/Right moves to the control rail.
class TvQuranReader extends StatefulWidget {
  final Surah surah;
  final int? initialAyahNumber;

  const TvQuranReader({super.key, required this.surah, this.initialAyahNumber});

  @override
  State<TvQuranReader> createState() => _TvQuranReaderState();
}

class _TvQuranReaderState extends State<TvQuranReader> {
  final _storage = getIt<IStorageService>();
  late final QuranViewModel _vm = QuranViewModel(
    audioCenter: getIt<AudioCenter>(),
    surahService: getIt<SurahServices>(),
  );
  final _listFocus = FocusNode(debugLabel: 'tv-verse-list');

  ReadingProgressController? _progress;
  late double _fontSize = TvFontSize.load(_storage);
  late QuranReaderViewMode _viewMode =
      ReadingPreferences.fromStorage(_storage).readerViewMode;
  int _cursor = 0;
  bool _listFocused = false;
  bool _fullScreen = false;
  bool _isAutoSwitching = false;

  Surah? get _surah => _vm.surah;
  int get _offset => _vm.shouldShowBismillah(_surah?.number) ? 1 : 0;

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreenView('TV Quran Reader');
    _vm.initiateListeners();
    _vm.playingIndexNotifier.addListener(_onPlayingIndexChanged);
    _vm.audioCenter.addListener(_onAudioCenterChanged);
    _listFocus.addListener(() {
      if (mounted) setState(() => _listFocused = _listFocus.hasFocus);
    });
    _load();
  }

  Future<void> _load() async {
    await _vm.initialize(widget.surah.number);
    if (!mounted) return;
    final surah = _surah;
    if (surah != null) {
      _progress = ReadingProgressController(
        surahNumber: surah.number,
        totalVerses: surah.ayahs.length,
        storageService: _storage,
        onProgressSaved: (_) {},
        trackingMode: _storage.getProgressTrackingMode(),
      );
      final start = (widget.initialAyahNumber ?? 1) - 1;
      _cursor = start.clamp(0, surah.ayahs.length - 1);
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _listFocus.requestFocus();
      if (_cursor > 0) _vm.scrollToVerse(_cursor, isAnimated: false);
    });
  }

  @override
  void dispose() {
    _savePosition();
    _progress?.dispose();
    _vm.playingIndexNotifier.removeListener(_onPlayingIndexChanged);
    _vm.audioCenter.removeListener(_onAudioCenterChanged);
    _vm.dispose();
    _listFocus.dispose();
    super.dispose();
  }

  void _savePosition() {
    final surah = _surah;
    if (surah == null) return;
    unawaited(
      TvReadingPosition(surah.number, _cursor + 1).save(_storage),
    );
  }

  void _onPlayingIndexChanged() {
    final idx = _vm.playingIndexNotifier.value;
    if (idx == null || idx == _cursor || !mounted) return;
    setState(() => _cursor = idx);
  }

  void _onAudioCenterChanged() {
    if (!mounted || _isAutoSwitching) return;
    if (_vm.audioCenter.playbackOwner != PlaybackOwner.reading) return;
    final playing = _vm.audioCenter.currentSurahNumber;
    if (playing == null || playing == widget.surah.number) return;
    _isAutoSwitching = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openSurah(playing);
    });
  }

  void _openSurah(int number) {
    _progress?.saveProgress();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TvQuranReader(surah: findSurahByNumber(number)),
      ),
    );
  }

  void _moveCursor(int delta) {
    final surah = _surah;
    if (surah == null) return;
    final next = (_cursor + delta).clamp(0, surah.ayahs.length - 1);
    if (next == _cursor) return;
    setState(() => _cursor = next);
    _vm.scrollToVerse(next);
  }

  Future<void> _playFromCursor() async {
    final surah = _surah;
    if (surah == null) return;
    if (surah.isSurahLevelAudio) {
      await _vm.togglePlayPause();
    } else {
      _vm.onAyahControlPressed(_cursor);
    }
  }

  Future<void> _toggleBookmark() async {
    final surah = _surah;
    if (surah == null) return;
    final ayah = surah.ayahs[_cursor];
    if (_storage.isBookmarked(surah.number, ayah.numberInSurah)) {
      await _storage.removeBookmark(surah.number, ayah.numberInSurah);
    } else {
      await _storage.addBookmark(Bookmark(
        surah: surah,
        ayah: ayah,
        viewContext: BookmarkViewContext.surah,
        timestamp: DateTime.now(),
      ));
    }
    if (mounted) setState(() {});
  }

  Future<void> _changeFont(double delta) async {
    final next = (_fontSize + delta).clamp(TvFontSize.min, TvFontSize.max);
    if (next == _fontSize) return;
    await TvFontSize.save(_storage, next.toDouble());
    if (!mounted) return;
    setState(() => _fontSize = next.toDouble());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _vm.scrollToVerse(_cursor, isAnimated: false);
    });
  }

  Future<void> _toggleTranslation(ReadingPreferences prefs) async {
    await setShowTranslationPreference(_storage, !prefs.showTranslation);
    if (mounted) setState(() {});
  }

  Future<void> _toggleTransliteration(ReadingPreferences prefs) async {
    await setShowTransliterationPreference(
      _storage,
      !prefs.showTransliteration,
    );
    if (mounted) setState(() {});
  }

  bool get _focusMode => _viewMode == QuranReaderViewMode.verseFocus;

  void _enterFullScreen() {
    setState(() => _fullScreen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _listFocus.requestFocus();
    });
  }

  void _exitFullScreen() {
    if (!_fullScreen) return;
    setState(() => _fullScreen = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _listFocus.requestFocus();
      if (!_focusMode) _vm.scrollToVerse(_cursor, isAnimated: false);
    });
  }

  Future<void> _toggleViewMode() async {
    final next = _focusMode
        ? QuranReaderViewMode.normal
        : QuranReaderViewMode.verseFocus;
    await setQuranReaderViewModePreference(_storage, next);
    if (!mounted) return;
    setState(() => _viewMode = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _listFocus.requestFocus();
      if (next == QuranReaderViewMode.normal) {
        _vm.scrollToVerse(_cursor, isAnimated: false);
      }
    });
  }

  KeyEventResult _onListKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final surah = _surah;
    if (surah == null) return KeyEventResult.ignored;

    if (key == LogicalKeyboardKey.arrowDown) {
      if (_cursor >= surah.ayahs.length - 1) return KeyEventResult.ignored;
      _moveCursor(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_cursor == 0) return KeyEventResult.ignored;
      _moveCursor(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.channelDown) {
      _moveCursor(5);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.channelUp) {
      _moveCursor(-5);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.select ||
            key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.gameButtonA)) {
      if (_fullScreen) {
        _vm.togglePlayPause();
      } else {
        _playFromCursor();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final surah = _surah;

    Widget body;
    if (_vm.isLoading) {
      body = const Center(
        child: CircularProgressIndicator(color: TvPalette.accent),
      );
    } else if (_vm.hasError || surah == null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.quranViewErrorTitle,
              style: const TextStyle(fontSize: 24, color: Colors.white),
            ),
            const SizedBox(height: 20),
            TvActionButton(
              icon: Icons.refresh_rounded,
              label: l10n.errorRetryButton,
              autofocus: true,
              onSelect: () {
                setState(() => _vm.isLoading = true);
                _load();
              },
            ),
          ],
        ),
      );
    } else {
      final prefs = ReadingPreferences.fromStorage(_storage);
      final reading = _focusMode
          ? _buildFocusVerse(surah, prefs, plain: _fullScreen)
          : _buildVerseList(surah, prefs, plain: _fullScreen);
      body = _fullScreen
          ? Column(
              children: [
                Expanded(child: reading),
                const SizedBox(height: 8),
                Text(
                  l10n.tvFullScreenHint,
                  style: const TextStyle(
                    fontSize: 14,
                    color: TvPalette.textSecondary,
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 260, child: _buildRail(surah, prefs)),
                const SizedBox(width: 28),
                Expanded(child: reading),
              ],
            );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.mediaPlayPause): () =>
            _vm.togglePlayPause(),
        const SingleActivator(LogicalKeyboardKey.mediaPlay): () {
          if (!_vm.isPlayingNotifier.value) _vm.togglePlayPause();
        },
        const SingleActivator(LogicalKeyboardKey.mediaPause): () {
          if (_vm.isPlayingNotifier.value) _vm.audioPlayer.pause();
        },
      },
      child: PopScope(
        canPop: !_fullScreen,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) {
            _savePosition();
            _progress?.saveProgress();
            return;
          }
          _exitFullScreen();
        },
        child: Scaffold(
          backgroundColor: TvPalette.background,
          body: Padding(padding: tvSafeArea, child: body),
        ),
      ),
    );
  }

  Widget _buildRail(Surah surah, ReadingPreferences prefs) {
    final l10n = context.l10n;
    final ayah = surah.ayahs[_cursor];
    final bookmarked = _storage.isBookmarked(surah.number, ayah.numberInSurah);

    return FocusTraversalGroup(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                surah.name.replaceAll('سُورَةُ ', ''),
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Kitab',
                  fontSize: 34,
                  color: TvPalette.textPrimary,
                ),
              ),
            ),
            Text(
              '${surah.number}. ${surah.englishName}',
              textDirection: TextDirection.ltr,
              textAlign: Directionality.of(context) == TextDirection.rtl
                  ? TextAlign.right
                  : TextAlign.left,
              style: GoogleFonts.cairo(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: TvPalette.textPrimary,
              ),
            ),
            Text(
              '${l10n.verseNumberLabel(_cursor + 1)} / ${surah.ayahs.length}',
              style: const TextStyle(
                fontSize: 15,
                color: TvPalette.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<bool>(
              valueListenable: _vm.isPlayingNotifier,
              builder: (context, playing, _) => TvActionButton(
                icon: playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                label: playing ? l10n.tvPause : l10n.tvPlay,
                active: playing,
                onSelect: _vm.togglePlayPause,
              ),
            ),
            const SizedBox(height: 10),
            TvActionButton(
              icon: Icons.fullscreen_rounded,
              label: l10n.tvFullScreen,
              onSelect: _enterFullScreen,
            ),
            const SizedBox(height: 10),
            TvActionButton(
              icon: bookmarked
                  ? Icons.bookmark_remove_rounded
                  : Icons.bookmark_add_rounded,
              label: bookmarked ? l10n.tvRemoveBookmark : l10n.tvBookmarkVerse,
              active: bookmarked,
              onSelect: _toggleBookmark,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _TvIconButton(
                  icon: Icons.text_decrease_rounded,
                  label: l10n.tvTextSmaller,
                  onSelect: _fontSize > TvFontSize.min
                      ? () => _changeFont(-TvFontSize.step)
                      : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        l10n.quranSettingsFontSize,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: TvPalette.textSecondary,
                        ),
                      ),
                      Text(
                        _fontSize.round().toString(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: TvPalette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                _TvIconButton(
                  icon: Icons.text_increase_rounded,
                  label: l10n.tvTextLarger,
                  onSelect: _fontSize < TvFontSize.max
                      ? () => _changeFont(TvFontSize.step)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 10),
            TvActionButton(
              icon: Icons.translate_rounded,
              label: l10n.translationLabel,
              active: prefs.showTranslation,
              onSelect: () => _toggleTranslation(prefs),
            ),
            const SizedBox(height: 10),
            TvActionButton(
              icon: Icons.abc_rounded,
              label: l10n.transliterationLabel,
              active: prefs.showTransliteration,
              onSelect: () => _toggleTransliteration(prefs),
            ),
            const SizedBox(height: 10),
            TvActionButton(
              icon: _focusMode
                  ? Icons.view_list_rounded
                  : Icons.auto_stories_rounded,
              label: _focusMode
                  ? l10n.quranSettingsLayoutList
                  : l10n.quranSettingsLayoutFocus,
              active: _focusMode,
              onSelect: _toggleViewMode,
            ),
            const SizedBox(height: 10),
            if (surah.number > 1) ...[
              TvActionButton(
                icon: Icons.skip_previous_rounded,
                label: l10n.quranReadPreviousSurah,
                onSelect: () => _openSurah(surah.number - 1),
              ),
              const SizedBox(height: 10),
            ],
            if (surah.number < 114)
              TvActionButton(
                icon: Icons.skip_next_rounded,
                label: l10n.quranReadNextSurah,
                onSelect: () => _openSurah(surah.number + 1),
              ),
            const SizedBox(height: 16),
            Text(
              l10n.tvReaderHint,
              style: const TextStyle(
                fontSize: 13,
                color: TvPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFocusVerse(
    Surah surah,
    ReadingPreferences prefs, {
    bool plain = false,
  }) {
    return Focus(
      focusNode: _listFocus,
      onKeyEvent: _onListKey,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _vm.playingIndexNotifier,
          _vm.isPlayingNotifier,
        ]),
        builder: (context, _) {
          final playingIdx = _vm.isPlayingNotifier.value
              ? _vm.playingIndexNotifier.value
              : null;
          return LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        (constraints.maxHeight - 48).clamp(0, 10000).toDouble(),
                  ),
                  child: Center(
                    child: VisibilityDetector(
                      key: ValueKey('tv_focus_${surah.number}_$_cursor'),
                      onVisibilityChanged: (info) =>
                          _progress?.onVerseVisibilityChanged(
                              _cursor, info.visibleFraction),
                      child: _TvVerse(
                        surah: surah,
                        index: _cursor,
                        showBismillah: _offset == 1,
                        prefs: prefs,
                        fontSize: _fontSize,
                        isCursor: true,
                        plain: plain,
                        listFocused: _listFocused,
                        isPlaying: _cursor == playingIdx,
                        isBookmarked: _storage.isBookmarked(
                          surah.number,
                          surah.ayahs[_cursor].numberInSurah,
                        ),
                        onTap: _playFromCursor,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildVerseList(
    Surah surah,
    ReadingPreferences prefs, {
    bool plain = false,
  }) {
    final offset = _offset;
    return Focus(
      focusNode: _listFocus,
      onKeyEvent: _onListKey,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _vm.playingIndexNotifier,
          _vm.isPlayingNotifier,
        ]),
        builder: (context, _) {
          final playingIdx = _vm.isPlayingNotifier.value
              ? _vm.playingIndexNotifier.value
              : null;
          return ScrollablePositionedList.builder(
            itemCount: surah.ayahs.length + offset,
            itemScrollController: _vm.itemScrollController,
            itemPositionsListener: _vm.itemPositionsListener,
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemBuilder: (context, index) {
              if (offset == 1 && index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    Bismillah.glyph,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: GoogleFonts.amiri(
                      fontSize: _fontSize,
                      color: TvPalette.textPrimary,
                    ),
                  ),
                );
              }
              final i = index - offset;
              return VisibilityDetector(
                key: ValueKey('tv_ayah_vis_${surah.number}_$i'),
                onVisibilityChanged: (info) => _progress
                    ?.onVerseVisibilityChanged(i, info.visibleFraction),
                child: _TvVerse(
                  surah: surah,
                  index: i,
                  showBismillah: offset == 1,
                  prefs: prefs,
                  fontSize: _fontSize,
                  isCursor: i == _cursor,
                  plain: plain,
                  listFocused: _listFocused,
                  isPlaying: i == playingIdx,
                  isBookmarked: _storage.isBookmarked(
                    surah.number,
                    surah.ayahs[i].numberInSurah,
                  ),
                  onTap: () {
                    setState(() => _cursor = i);
                    _listFocus.requestFocus();
                    _playFromCursor();
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TvIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onSelect;

  const _TvIconButton({required this.icon, required this.label, this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: TvFocusable(
        onSelect: onSelect,
        semanticLabel: label,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        builder: (context, focused) => Container(
          width: 56,
          height: 48,
          color: focused ? TvPalette.accent : TvPalette.card,
          child: Icon(
            icon,
            size: 24,
            color: onSelect == null
                ? TvPalette.textSecondary.withValues(alpha: 0.4)
                : (focused ? TvPalette.background : TvPalette.textPrimary),
          ),
        ),
      ),
    );
  }
}

TextDirection _directionOf(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;

class _TvVerse extends StatelessWidget {
  final Surah surah;
  final int index;
  final bool showBismillah;
  final ReadingPreferences prefs;
  final double fontSize;
  final bool isCursor;
  final bool plain;
  final bool listFocused;
  final bool isPlaying;
  final bool isBookmarked;
  final VoidCallback onTap;

  const _TvVerse({
    required this.surah,
    required this.index,
    required this.showBismillah,
    required this.prefs,
    required this.fontSize,
    required this.isCursor,
    this.plain = false,
    required this.listFocused,
    required this.isPlaying,
    required this.isBookmarked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ayah = surah.ayahs[index];
    final text = showBismillah && index == 0
        ? Bismillah.trimLeadingForDisplay(ayah.text)
        : ayah.text;
    final focused = isCursor && listFocused;
    final secondarySize = (fontSize * 0.42).clamp(16.0, 28.0).toDouble();

    final Color border;
    if (focused) {
      border = TvPalette.focus;
    } else if (isPlaying) {
      border = TvPalette.accent;
    } else if (isCursor) {
      border = TvPalette.accent.withValues(alpha: 0.45);
    } else {
      border = Colors.transparent;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
        decoration: BoxDecoration(
          color: plain
              ? Colors.transparent
              : (isCursor || isPlaying ? TvPalette.card : TvPalette.surface),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: plain ? Colors.transparent : border,
            width: 3,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  context.l10n.verseNumberLabel(ayah.numberInSurah),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: TvPalette.textSecondary,
                  ),
                ),
                const Spacer(),
                if (isPlaying)
                  const Icon(
                    Icons.graphic_eq_rounded,
                    color: TvPalette.accent,
                    size: 24,
                  ),
                if (isBookmarked) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.bookmark_rounded,
                    color: TvPalette.focus,
                    size: 24,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${QuranArabicDisplay.forCard(text)} '
              '${QuranArabicDisplay.ayahNumberOrnament(ayah.numberInSurah)}',
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: QuranArabicDisplay.fontStyle(
                prefs.arabicFontFamily,
                TextStyle(
                  fontSize: fontSize,
                  height: 1.9,
                  color: TvPalette.textPrimary,
                ),
              ),
            ),
            if (prefs.showTransliteration &&
                (ayah.transliteration ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                ayah.transliteration!.trim(),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: secondarySize,
                  fontStyle: FontStyle.italic,
                  color: TvPalette.textSecondary,
                ),
              ),
            ],
            if (prefs.showTranslation &&
                (ayah.translation ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                ayah.translation!.trim(),
                textDirection: _directionOf(ayah.translation!),
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontSize: secondarySize,
                  height: 1.4,
                  color: TvPalette.textPrimary.withValues(alpha: 0.9),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
