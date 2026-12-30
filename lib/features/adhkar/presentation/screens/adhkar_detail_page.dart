import 'package:adhkar/adhkar.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/services/tts_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

@RoutePage()
class AdhkarDetailPage extends StatefulWidget {
  final String adhkarId;
  final int initialIndex;

  const AdhkarDetailPage({
    super.key,
    @PathParam() required this.adhkarId,
    @PathParam() required this.initialIndex,
  });

  @override
  State<AdhkarDetailPage> createState() => _AdhkarDetailPageState();
}

class _AdhkarDetailPageState extends State<AdhkarDetailPage> {
  final _ttsService = TtsService();
  late final Adhkar _adhkar = AdhkarService.getById(widget.adhkarId);
  late final PageController _pageController;
  late int _currentIndex;
  bool _isSpeakingTranslation = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _adhkar.adhkars.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    _initTts();
  }

  Future<void> _initTts() async {
    await _ttsService.init();
    _ttsService.setHandler(
      onStart: () {},
      onCompletion: () => setState(() {
        _isSpeakingTranslation = false;
      }),
      onPause: () => setState(() {
        _isSpeakingTranslation = false;
      }),
    );
  }

  @override
  void dispose() {
    _ttsService.stop();
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    _ttsService.stop();
    setState(() {
      _currentIndex = index;
      _isSpeakingTranslation = false;
    });
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _adhkar.adhkars.length) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _toggleTranslationTts() {
    final item = _adhkar.adhkars[_currentIndex];
    if (_isSpeakingTranslation) {
      _ttsService.stop();
      setState(() => _isSpeakingTranslation = false);
    } else {
      _ttsService.stop();
      setState(() => _isSpeakingTranslation = true);
      _ttsService.speak(item.translationText, language: "en-US");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B0B0B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final secondaryText =
        isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final multiple = _adhkar.adhkars.length > 1;
    final canGoBack = _currentIndex > 0;
    final canGoForward = _currentIndex < _adhkar.adhkars.length - 1;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, size: 20, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _adhkar.title,
              style: GoogleFonts.outfit(
                color: textColor,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (multiple) ...[
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swipe_rounded, size: 14, color: secondaryText),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.adhkarDetailSwipeHint,
                    style: GoogleFonts.inter(
                      color: secondaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          if (multiple) ...[
            IconButton(
              tooltip: 'Previous',
              onPressed: canGoBack ? () => _goToPage(_currentIndex - 1) : null,
              icon: Icon(Icons.chevron_left_rounded, color: textColor),
            ),
            IconButton(
              tooltip: 'Next',
              onPressed:
                  canGoForward ? () => _goToPage(_currentIndex + 1) : null,
              icon: Icon(Icons.chevron_right_rounded, color: textColor),
            ),
          ],
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: _adhkar.adhkars.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) {
          return _AdhkarItemBody(
            item: _adhkar.adhkars[index],
            count: index + 1,
            total: _adhkar.adhkars.length,
            isSpeakingTranslation:
                _isSpeakingTranslation && index == _currentIndex,
            onToggleTranslationTts:
                index == _currentIndex ? _toggleTranslationTts : null,
          );
        },
      ),
    );
  }
}

class _AdhkarItemBody extends StatelessWidget {
  final AdhkarData item;
  final int count;
  final int total;
  final bool isSpeakingTranslation;
  final VoidCallback? onToggleTranslationTts;

  const _AdhkarItemBody({
    required this.item,
    required this.count,
    required this.total,
    required this.isSpeakingTranslation,
    required this.onToggleTranslationTts,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final secondaryText =
        isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? Colors.white : const Color(0xFF111827),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count/$total',
              style: GoogleFonts.inter(
                color: isDark ? Colors.black : Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F0F0F) : const Color(0xFF111827),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2FA2B1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Read',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 24),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    item.arabicText,
                    style: const TextStyle(
                      fontFamily: 'Kitab',
                      fontSize: 24,
                      color: Colors.white,
                      height: 1.8,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (item.transliterationText.isNotEmpty) ...[
            Text(
              item.transliterationText,
              style: GoogleFonts.inter(
                color: secondaryText,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
          ],
          Row(
            children: [
              Text(
                context.l10n.translationLabel,
                style: GoogleFonts.outfit(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onToggleTranslationTts,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isSpeakingTranslation
                        ? const Color(0xFF2FA2B1).withValues(alpha: 0.2)
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSpeakingTranslation
                        ? Icons.stop_circle_outlined
                        : Icons.volume_up_outlined,
                    size: 20,
                    color: isSpeakingTranslation
                        ? const Color(0xFF2FA2B1)
                        : secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.translationText,
            style: GoogleFonts.inter(
              color: secondaryText,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          if (item.urlReference.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Reference',
              style: GoogleFonts.outfit(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              item.urlReference,
              style: GoogleFonts.inter(
                color: secondaryText,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
