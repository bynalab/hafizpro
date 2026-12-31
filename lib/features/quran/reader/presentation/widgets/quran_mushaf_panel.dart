import 'dart:math' as math;
import 'dart:ui' show BoxWidthStyle;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_surah_layout.dart';
import 'package:hafiz_test/features/quran/reader/presentation/mushaf_verses_on_screen.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_excerpt.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/util/bismillah.dart';
import 'package:hafiz_test/util/quran_arabic_display.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/bismillah_line.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/quran_adjacent_reader_nav_bar.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/verse_text_menu.dart';
import 'package:hafiz_test/util/reading_preferences.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Madani-style page turns: Arabic only, continuous mushaf-like flow; ayat are
/// separated only by verse-number ornaments (no translation/transliteration).
class QuranMushafPanel extends StatelessWidget {
  const QuranMushafPanel({
    super.key,
    required this.lines,
    required this.slices,
    required this.pageController,
    required this.versesOnScreen,
    required this.prefs,
    required this.onPageChanged,
    required this.playingIndexNotifier,
    required this.currentBismillah,
    required this.onPlayFrom,
    required this.dark,
    required this.contentBottomInset,
    this.readingProgressController,
    this.showSurahBoundaries = false,
    this.onPreviousNav,
    this.onNextNav,
    this.previousNavLabel,
    this.nextNavLabel,
  });

  final List<MushafVerseLine> lines;
  final List<MushafPageSlice> slices;
  final PageController pageController;
  final MushafVersesOnScreen versesOnScreen;
  final ReadingPreferences prefs;
  final ValueChanged<int> onPageChanged;
  final ValueNotifier<int?> playingIndexNotifier;

  /// The verse that the bismillah being recited comes before.
  final ValueListenable<int?> currentBismillah;

  /// Plays from the verse picked in the menu on selected text.
  final ValueChanged<int> onPlayFrom;
  final bool dark;

  /// Clears [BottomAudioControls] when visible; 0 when hidden (see
  /// [BottomAudioControls.readerBottomClearance]).
  final double contentBottomInset;
  final ReadingProgressController? readingProgressController;

  /// When true (e.g. Juz reader), inserts surah titles and basmallah at each
  /// surah boundary within the flat verse sequence.
  final bool showSurahBoundaries;

  final VoidCallback? onPreviousNav;
  final VoidCallback? onNextNav;
  final String? previousNavLabel;
  final String? nextNavLabel;

  void _onSliceChanged(int i) {
    HapticFeedback.selectionClick();
    onPageChanged(i);
  }

  @override
  Widget build(BuildContext context) {
    if (slices.isEmpty) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        _MushafBackgroundVeil(dark: dark),
        Column(
          children: [
            Expanded(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: PageView.builder(
                  controller: pageController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  itemCount: slices.length,
                  onPageChanged: _onSliceChanged,
                  itemBuilder: (context, sliceIndex) {
                    return Directionality(
                      textDirection: TextDirection.ltr,
                      child: _MushafSlicePage(
                        lines: lines,
                        slice: slices[sliceIndex],
                        versesOnScreen: versesOnScreen,
                        prefs: prefs,
                        dark: dark,
                        playingIndexNotifier: playingIndexNotifier,
                        currentBismillah: currentBismillah,
                        onPlayFrom: onPlayFrom,
                        readingProgressController: readingProgressController,
                        showSurahBoundaries: showSurahBoundaries,
                      ),
                    );
                  },
                ),
              ),
            ),
            QuranAdjacentReaderNavBar(
              onPrevious: onPreviousNav,
              previousLabel: previousNavLabel,
              onNext: onNextNav,
              nextLabel: nextNavLabel,
            ),
            SizedBox(height: contentBottomInset),
          ],
        ),
      ],
    );
  }
}

class _MushafBackgroundVeil extends StatelessWidget {
  const _MushafBackgroundVeil({required this.dark});

  final bool dark;

  static const Color _quranLightScaffold = Color(0xFFF9FAFB);
  static const Color _headerTintLight = Color(0xFF78B7C6);
  static const Color _headerTintDark = Color(0xFF1D353B);

  @override
  Widget build(BuildContext context) {
    final base =
        dark ? Theme.of(context).scaffoldBackgroundColor : _quranLightScaffold;
    final headerTint = dark ? _headerTintDark : _headerTintLight;
    final topWash = Color.lerp(base, headerTint, dark ? 0.09 : 0.055)!;
    final midBlend = Color.lerp(base, headerTint, dark ? 0.035 : 0.02)!;

    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                topWash,
                midBlend,
                base,
                base,
              ],
              stops: const [0.0, 0.1, 0.28, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mushaf uses looser line height than list cards for easier reading.
const double _mushafArabicLineHeight = 2.85;

TextStyle _mushafArabicTextStyle(ReadingPreferences prefs, Color color) {
  final baseStyle = TextStyle(
    fontSize: prefs.arabicFontSize,
    height: _mushafArabicLineHeight,
    color: color,
  );
  final family = prefs.arabicFontFamily.toString().toLowerCase();
  switch (family) {
    case 'amiri':
      return GoogleFonts.amiri(textStyle: baseStyle);
    case 'lateef':
      return GoogleFonts.lateef(textStyle: baseStyle);
    case 'scheherazade new':
      return GoogleFonts.scheherazadeNew(textStyle: baseStyle);
    default:
      return GoogleFonts.amiri(textStyle: baseStyle);
  }
}

const _verseGap = '  ';

String _verseArabic(MushafVerseLine line) =>
    QuranArabicDisplay.forCard(line.displayArabic);

String _verseText(MushafVerseLine line) => '${_verseArabic(line)} ';

String _verseNumber(MushafVerseLine line) =>
    QuranArabicDisplay.ayahNumberOrnament(line.ayah.numberInSurah);

List<InlineSpan> _mushafVerseSpans({
  required List<MushafVerseLine> verses,
  required TextStyle style,
}) {
  return [
    for (final (i, verse) in verses.indexed) ...[
      if (i > 0) TextSpan(text: _verseGap, style: style),
      TextSpan(
        style: style,
        children: [
          TextSpan(text: _verseText(verse)),
          TextSpan(
            text: _verseNumber(verse),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ],
  ];
}

/// Where each of [verses] sits in their text.
List<TextSelection> _verseSelections(List<MushafVerseLine> verses) {
  final selections = <TextSelection>[];
  var start = 0;
  for (final verse in verses) {
    final end = start + _verseText(verse).length + _verseNumber(verse).length;
    selections.add(TextSelection(baseOffset: start, extentOffset: end));
    start = end + _verseGap.length;
  }
  return selections;
}

/// Paints the highlight behind the current verse. Styling the text instead would
/// clear the words people have selected each time the verse changes.
class _VerseHighlightPainter extends CustomPainter {
  _VerseHighlightPainter({
    required this.currentVerse,
    required this.boxesOf,
    required this.color,
  }) : super(repaint: currentVerse);

  final ValueListenable<int?> currentVerse;

  /// Where a verse is, one box or more for each line.
  final Iterable<Rect> Function(int? verse) boxesOf;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final box in boxesOf(currentVerse.value)) {
      canvas.drawRect(box, paint);
    }
  }

  @override
  bool shouldRepaint(_VerseHighlightPainter oldDelegate) => true;
}

class _MushafSurahBoundaryHeader extends StatelessWidget {
  const _MushafSurahBoundaryHeader({
    required this.surah,
    required this.dark,
  });

  final Surah surah;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ruleColor =
        (dark ? Colors.white : AppColors.black500).withValues(alpha: 0.22);
    final titleColor = dark ? const Color(0xFFE5E7EB) : const Color(0xFF1F2937);
    final subColor = dark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                  child: Divider(height: 1, thickness: 1, color: ruleColor)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  surah.englishName,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                    height: 1.2,
                  ),
                ),
              ),
              Expanded(
                  child: Divider(height: 1, thickness: 1, color: ruleColor)),
            ],
          ),
          if (surah.name.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              surah.name,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.amiri(
                fontSize: 22,
                height: 1.35,
                color: subColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The bismillah on a Mushaf page. Scrolls the page to it when it is recited.
class _MushafBismillah extends StatefulWidget {
  const _MushafBismillah({
    required this.verseIndex,
    required this.current,
    required this.prefs,
    required this.textColor,
  });

  final int verseIndex;
  final ValueListenable<int?> current;
  final ReadingPreferences prefs;
  final Color textColor;

  @override
  State<_MushafBismillah> createState() => _MushafBismillahState();
}

class _MushafBismillahState extends State<_MushafBismillah> {
  @override
  void initState() {
    super.initState();
    widget.current.addListener(_scrollAfterLayout);
    _scrollAfterLayout();
  }

  @override
  void didUpdateWidget(_MushafBismillah oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current == widget.current) return;
    oldWidget.current.removeListener(_scrollAfterLayout);
    widget.current.addListener(_scrollAfterLayout);
  }

  @override
  void dispose() {
    widget.current.removeListener(_scrollAfterLayout);
    super.dispose();
  }

  void _scrollAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.current.value != widget.verseIndex) return;
      _scrollPageTo(context, context.findRenderObject()!);
    });
  }

  @override
  Widget build(BuildContext context) => BismillahLine(
        verseIndex: widget.verseIndex,
        current: widget.current,
        style: _mushafArabicTextStyle(widget.prefs, widget.textColor).copyWith(
          fontSize: 31,
          height: 2.3,
        ),
      );
}

/// Scrolls the Mushaf page to [target], or to [rect] inside it. Does nothing
/// when that is already fully visible.
void _scrollPageTo(BuildContext context, RenderObject target, {Rect? rect}) {
  final viewport = RenderAbstractViewport.of(target);
  double offsetFor(double alignment) =>
      viewport.getOffsetToReveal(target, alignment, rect: rect).offset;

  final position = Scrollable.of(context).position;
  final atTop = offsetFor(0);
  final atBottom = offsetFor(1);
  if (position.pixels >= atBottom && position.pixels <= atTop) return;

  // Leaves some earlier text above it. A verse taller than the screen starts
  // at the top.
  final offset = math.min(offsetFor(0.2), atTop);
  position.animateTo(
    offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    duration: const Duration(milliseconds: 350),
    curve: Curves.easeOutCubic,
  );
}

/// Continuous Arabic text for a run of verses of one surah. Highlights the current verse and
/// scrolls the page to it.
class _MushafAyahBlock extends StatefulWidget {
  const _MushafAyahBlock({
    required this.verses,
    required this.versesOnScreen,
    required this.progressController,
    required this.playingIndexNotifier,
    required this.onPlayFrom,
    required this.prefs,
    required this.textColor,
    required this.dark,
  });

  final List<MushafVerseLine> verses;
  final MushafVersesOnScreen versesOnScreen;
  final ReadingProgressController? progressController;
  final ValueNotifier<int?> playingIndexNotifier;
  final ValueChanged<int> onPlayFrom;
  final ReadingPreferences prefs;
  final Color textColor;
  final bool dark;

  @override
  State<_MushafAyahBlock> createState() => _MushafAyahBlockState();
}

class _MushafAyahBlockState extends State<_MushafAyahBlock> {
  final _textKey = GlobalKey();

  /// Where each verse sits in the text.
  late List<TextSelection> _selections = _verseSelections(widget.verses);

  /// The verses last reported to the progress controller as showing.
  var _showing = <int>{};

  @override
  void initState() {
    super.initState();
    widget.versesOnScreen.add(_findVersesOnScreen);
    widget.playingIndexNotifier.addListener(_scrollAfterLayout);
    _scrollAfterLayout();
  }

  @override
  void didUpdateWidget(_MushafAyahBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.verses, widget.verses)) {
      _selections = _verseSelections(widget.verses);
    }
    if (oldWidget.playingIndexNotifier != widget.playingIndexNotifier) {
      oldWidget.playingIndexNotifier.removeListener(_scrollAfterLayout);
      widget.playingIndexNotifier.addListener(_scrollAfterLayout);
    }
  }

  @override
  void dispose() {
    _reportProgress({});
    widget.versesOnScreen.remove(_findVersesOnScreen);
    widget.playingIndexNotifier.removeListener(_scrollAfterLayout);
    super.dispose();
  }

  void _scrollAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _scrollToCurrentVerse();
    });
  }

  void _scrollToCurrentVerse() {
    final current = widget.playingIndexNotifier.value;
    final index =
        widget.verses.indexWhere((verse) => verse.playingIndex == current);
    final text = _findEditable(_textKey.currentContext?.findRenderObject());
    if (index < 0 || text == null) return;

    // Keeps the words people are selecting in view.
    if (text.selection?.isCollapsed == false) return;

    final verse = _verseRect(text, _selections[index]);
    if (verse != null) _scrollPageTo(context, text, rect: verse);
  }

  /// Leaves out a verse that only shows in the top tenth of the page.
  Iterable<int> _findVersesOnScreen() {
    final text = _findEditable(_textKey.currentContext?.findRenderObject());
    if (text == null) return const [];

    final page =
        Scrollable.of(context).context.findRenderObject()! as RenderBox;
    double inText(double y) =>
        text.globalToLocal(page.localToGlobal(Offset(0, y))).dy;
    final top = inText(page.size.height * 0.1);
    final bottom = inText(page.size.height);

    return [
      for (final (index, verse) in _versesBetween(text, top, bottom))
        if (verse.bottom > top && verse.top < bottom) index,
    ];
  }

  /// The verses between two heights in [text], and where each one is. Only
  /// measures those, because measuring a whole long surah is slow.
  List<(int, Rect)> _versesBetween(
    RenderEditable text,
    double top,
    double bottom,
  ) {
    int offsetAt(double x, double y) =>
        text.getPositionForPoint(text.localToGlobal(Offset(x, y))).offset;

    // Arabic lines start at the right and end at the left.
    final first = offsetAt(text.size.width, top);
    final last = offsetAt(0, bottom);

    return [
      for (final (i, selection) in _selections.indexed)
        if (selection.end >= first && selection.start <= last)
          if (_verseRect(text, selection) case final verse?)
            (widget.verses[i].playingIndex, verse),
    ];
  }

  void _updateProgress(VisibilityInfo info) {
    if (!mounted) return;
    final text = _findEditable(_textKey.currentContext?.findRenderObject());
    if (text == null) return;

    final visible = info.visibleBounds;
    if (visible.isEmpty) return _reportProgress({});

    final page = Scrollable.of(context).position.viewportDimension;
    _reportProgress({
      for (final (index, verse)
          in _versesBetween(text, visible.top, visible.bottom))
        index: math.max(0, verse.intersect(visible).height) /
            math.min(verse.height, page),
    });
  }

  /// Tells the progress controller how much of each verse is showing. Verses
  /// not in [fractions] are hidden.
  void _reportProgress(Map<int, double> fractions) {
    final hidden = _showing.difference(fractions.keys.toSet());
    _showing = fractions.keys.toSet();

    for (final index in hidden) {
      widget.progressController?.onVerseVisibilityChanged(index, 0);
    }
    fractions.forEach(
      (index, fraction) =>
          widget.progressController?.onVerseVisibilityChanged(index, fraction),
    );
  }

  VerseExcerpt? _excerptOf(TextSelection selection) {
    return VerseExcerpt.ofArabic(
      surah: widget.verses.first.surah,
      verses: [
        for (final (i, verse) in widget.verses.indexed)
          (
            ayah: verse.ayah,
            arabic: _verseArabic(verse),
            start: _selections[i].start,
          ),
      ],
      selection: selection,
    );
  }

  /// Plays from the verse that [selection] starts in. Null when the reciter has
  /// one file per surah, because that can't start at a verse.
  VoidCallback? _playFrom(TextSelection selection) {
    if (widget.verses.first.surah.isSurahLevelAudio) return null;

    final verse =
        _selections.indexWhere((verse) => verse.end > selection.start);
    if (verse < 0) return null;
    return () => widget.onPlayFrom(widget.verses[verse].playingIndex);
  }

  Iterable<Rect> _boxesOf(int? current) {
    final index =
        widget.verses.indexWhere((verse) => verse.playingIndex == current);
    final text = _findEditable(_textKey.currentContext?.findRenderObject());
    if (index < 0 || text == null) return const [];

    return text
        .getBoxesForSelection(_selections[index])
        .map((box) => box.toRect());
  }

  Rect? _verseRect(RenderEditable text, TextSelection verse) {
    final boxes = text.getBoxesForSelection(verse);
    if (boxes.isEmpty) return null;
    return boxes
        .map((box) => box.toRect())
        .reduce((all, box) => all.expandToInclude(box));
  }

  RenderEditable? _findEditable(RenderObject? object) {
    if (object is RenderEditable) return object;
    RenderEditable? found;
    object?.visitChildren((child) => found ??= _findEditable(child));
    return found;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = widget.prefs;
    final baseStyle = _mushafArabicTextStyle(prefs, widget.textColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      // The text changes height when its font loads, or the text size changes.
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          _scrollAfterLayout();
          return true;
        },
        child: SizeChangedLayoutNotifier(
          child: VisibilityDetector(
            key: ValueKey(
              (widget.progressController, widget.verses.first.playingIndex),
            ),
            onVisibilityChanged: _updateProgress,
            child: CustomPaint(
              painter: _VerseHighlightPainter(
                currentVerse: widget.playingIndexNotifier,
                boxesOf: _boxesOf,
                color: const Color(0xFF78B7C6)
                    .withValues(alpha: widget.dark ? 0.18 : 0.12),
              ),
              child: SelectableText.rich(
                key: _textKey,
                TextSpan(
                  children: _mushafVerseSpans(
                    verses: widget.verses,
                    style: baseStyle,
                  ),
                ),
                textAlign: TextAlign.justify,
// Otherwise Flutter highlights Arabic up to the end of the line, even
// when the selection stops before it.
                selectionWidthStyle: BoxWidthStyle.tight,
                textDirection: TextDirection.rtl,
                strutStyle: StrutStyle(
                  fontSize: prefs.arabicFontSize,
                  height: _mushafArabicLineHeight,
                  fontFamily: baseStyle.fontFamily,
                  leadingDistribution: TextLeadingDistribution.even,
                  forceStrutHeight: true,
                ),
                contextMenuBuilder: (_, text) => VerseTextMenu(
                  text: text,
                  excerptOf: _excerptOf,
                  playFrom: _playFrom,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MushafSlicePage extends StatelessWidget {
  const _MushafSlicePage({
    required this.lines,
    required this.slice,
    required this.versesOnScreen,
    required this.prefs,
    required this.dark,
    required this.playingIndexNotifier,
    required this.currentBismillah,
    required this.onPlayFrom,
    required this.readingProgressController,
    required this.showSurahBoundaries,
  });

  final List<MushafVerseLine> lines;
  final MushafPageSlice slice;
  final MushafVersesOnScreen versesOnScreen;
  final ReadingPreferences prefs;
  final bool dark;
  final ValueNotifier<int?> playingIndexNotifier;
  final ValueListenable<int?> currentBismillah;
  final ValueChanged<int> onPlayFrom;
  final ReadingProgressController? readingProgressController;
  final bool showSurahBoundaries;

  bool _lineStartsSurahBlock(int lineIndex) {
    if (lineIndex <= 0) return true;
    return lines[lineIndex - 1].surah.number != lines[lineIndex].surah.number;
  }

  List<Widget> _buildJuzBoundaryChildren(Color textColor) {
    final children = <Widget>[];
    var group = <MushafVerseLine>[];

    void flushGroup() {
      if (group.isEmpty) return;
      children.add(_MushafAyahBlock(
        verses: group,
        versesOnScreen: versesOnScreen,
        progressController: readingProgressController,
        playingIndexNotifier: playingIndexNotifier,
        onPlayFrom: onPlayFrom,
        prefs: prefs,
        textColor: textColor,
        dark: dark,
      ));
      group = [];
    }

    for (var k = 0; k < slice.ayahIndices.length; k++) {
      final lineIndex = slice.ayahIndices[k];
      if (_lineStartsSurahBlock(lineIndex)) {
        flushGroup();
        final line = lines[lineIndex];
        final surah = line.surah;
        children.add(_MushafSurahBoundaryHeader(surah: surah, dark: dark));
        if (line.ayah.numberInSurah == 1 &&
            Bismillah.shouldShow(surah.number)) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MushafBismillah(
                verseIndex: line.playingIndex,
                current: currentBismillah,
                prefs: prefs,
                textColor: textColor,
              ),
            ),
          );
        }
      }
      group.add(lines[lineIndex]);
    }
    flushGroup();
    return children;
  }

  @override
  Widget build(BuildContext context) {
    const hPad = 10.0;
    const vPad = 14.0;
    final textColor = dark ? Colors.white : AppColors.black500;
    var showBismillahLine = false;
    if (!showSurahBoundaries && slice.ayahIndices.isNotEmpty) {
      final first = lines[slice.ayahIndices.first];
      showBismillahLine = first.ayah.numberInSurah == 1 &&
          Bismillah.shouldShow(first.surah.number);
    }

    final scrollBody = showSurahBoundaries
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildJuzBoundaryChildren(textColor),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showBismillahLine) ...[
                _MushafBismillah(
                  verseIndex: lines[slice.ayahIndices.first].playingIndex,
                  current: currentBismillah,
                  prefs: prefs,
                  textColor: textColor,
                ),
                const SizedBox(height: 10),
              ],
              _MushafAyahBlock(
                verses: [for (final i in slice.ayahIndices) lines[i]],
                versesOnScreen: versesOnScreen,
                progressController: readingProgressController,
                playingIndexNotifier: playingIndexNotifier,
                onPlayFrom: onPlayFrom,
                prefs: prefs,
                textColor: textColor,
                dark: dark,
              ),
            ],
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(hPad, vPad, hPad, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final viewportH = (constraints.maxHeight - 48)
                        .clamp(0.0, double.infinity);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(4, 18, 4, 22),
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: viewportH),
                        child: scrollBody,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
