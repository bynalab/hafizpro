import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/quran/reader/presentation/verse_passage.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// The image people share. It's as tall as its text needs.
class VerseShareImage extends StatelessWidget {
  const VerseShareImage({
    super.key,
    required this.reference,
    this.arabic,
    this.translation,
    this.translator,
  }) : assert(arabic != null || translation != null);

  /// Such as `Al-Baqara · 2:255`.
  final String reference;
  final String? arabic;
  final List<VerseTranslation>? translation;

  /// Shown under a translation that has no Arabic beside it.
  final String? translator;

  static const Color _gold = Color(0xFFD4AF37);
  static const Color _goldDim = Color(0xFFC9A961);
  static const Color _teal0 = Color(0xFF042823);
  static const Color _teal1 = Color(0xFF0D3D36);
  static const Color _teal2 = Color(0xFF145A50);

  static const double _width = 360;
  static const double _spacing = 20;

  static double _arabicFontSize(int len) {
    if (len <= 80) return 28;
    if (len <= 120) return 24;
    if (len <= 170) return 21;
    if (len <= 230) return 18;
    if (len <= 310) return 16;
    if (len <= 400) return 14;
    return 13.5;
  }

  @override
  Widget build(BuildContext context) {
    final arabic = this.arabic;
    final translation = this.translation;
    final translator = this.translator;

    // The same image for every text size and language on the phone.
    return MediaQuery.withNoTextScaling(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: _width,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_teal0, _teal1, _teal2],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.13,
                      child: Image.asset(
                        'assets/img/islamic_pattern_gold.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.center,
                        radius: 1.2,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.32),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _gold.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.07),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Divider(
                                  color: _gold.withValues(alpha: 0.38),
                                  thickness: 1,
                                  height: 1,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Image.asset(
                                  'assets/img/logo.png',
                                  height: 44,
                                  fit: BoxFit.contain,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, __, ___) => const SizedBox(
                                    height: 17,
                                    width: 17,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: _gold.withValues(alpha: 0.38),
                                  thickness: 1,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (arabic != null)
                            Text(
                              arabic,
                              textAlign: TextAlign.center,
                              textDirection: TextDirection.rtl,
                              style: GoogleFonts.scheherazadeNew(
                                fontSize: _arabicFontSize(arabic.length),
                                height: 1.78,
                                color: Colors.white.withValues(alpha: 0.96),
                              ),
                            ),
                          if (arabic != null && translation != null)
                            const SizedBox(height: _spacing),
                          if (translation != null)
                            _Translation(
                              verses: translation,
                              alone: arabic == null,
                            ),
                          const SizedBox(height: _spacing),
                          Text(
                            reference,
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _goldDim,
                              height: 1.35,
                            ),
                          ),
                          if (arabic == null && translator != null)
                            Text(
                              '${context.l10n.translationLabel}: $translator',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One text, to save space, with a gold number at the start of each verse.
class _Translation extends StatelessWidget {
  const _Translation({required this.verses, required this.alone});

  final List<VerseTranslation> verses;

  /// Without Arabic above it, the text is larger and brighter.
  final bool alone;

  static double _fontSize(int len, {required bool alone}) {
    if (alone) {
      if (len <= 120) return 19;
      if (len <= 240) return 16;
      if (len <= 480) return 14;
      return 12;
    }
    if (len <= 180) return 12;
    if (len <= 480) return 11;
    return 10;
  }

  @override
  Widget build(BuildContext context) {
    final length = verses.fold(0, (sum, verse) => sum + verse.text.length);
    final style = GoogleFonts.cairo(
      fontSize: _fontSize(length, alone: alone),
      height: 1.45,
      color: Colors.white.withValues(alpha: alone ? 0.96 : 0.76),
    );

    return Text.rich(
      TextSpan(
        children: [
          for (final (i, (:number, :text)) in verses.indexed) ...[
            if (i > 0) const TextSpan(text: '  '),
            if (number != null)
              TextSpan(
                // Doesn't break, so the number stays with its verse.
                text: '$number\u00A0',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w600,
                  color: VerseShareImage._gold,
                ),
              ),
            TextSpan(text: text),
          ],
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}
