import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Picks an inclusive verse range. Returns 0-based ayah indexes.
class RepeatVersesSheet extends StatefulWidget {
  final List<Ayah> ayahs;
  final int? initialAyahIndex;

  const RepeatVersesSheet({
    super.key,
    required this.ayahs,
    this.initialAyahIndex,
  });

  static Future<({int start, int end})?> show(
    BuildContext context, {
    required List<Ayah> ayahs,
    int? initialAyahIndex,
  }) {
    return showModalBottomSheet<({int start, int end})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => RepeatVersesSheet(
        ayahs: ayahs,
        initialAyahIndex: initialAyahIndex,
      ),
    );
  }

  @override
  State<RepeatVersesSheet> createState() => _RepeatVersesSheetState();
}

class _RepeatVersesSheetState extends State<RepeatVersesSheet> {
  late int? _start = _validInitial;
  int? _end;

  int? get _validInitial {
    final index = widget.initialAyahIndex;
    if (index == null) return null;
    if (index < 0 || index >= widget.ayahs.length) return null;
    return index;
  }

  void _onTap(int index) {
    final start = _start;
    final end = _end;
    setState(() {
      if (start == null || end != null) {
        _start = index;
        _end = null;
        return;
      }
      if (index == start) return;
      if (index < start) {
        _start = index;
        _end = start;
      } else {
        _end = index;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? const Color(0xFF2A6B6F) : const Color(0xFF004B40);
    final onSurface = isDark ? Colors.white : const Color(0xFF0F172A);
    final bgColor = isDark ? const Color(0xFF1E292B) : Colors.white;
    final l10n = context.l10n;
    final start = _start;
    final end = _end;
    final hasRange = start != null && end != null && end > start;

    final subtitle = hasRange
        ? l10n.repeatVersesSelected(start + 1, end + 1)
        : (start == null
            ? l10n.repeatVersesPickStart
            : l10n.repeatVersesPickEnd);

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: onSurface.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.repeatVersesTitle,
                            style: GoogleFonts.montserrat(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: GoogleFonts.montserrat(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: onSurface),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1,
                  ),
                  itemCount: widget.ayahs.length,
                  itemBuilder: (context, index) {
                    final inRange = start != null &&
                        end != null &&
                        index >= start &&
                        index <= end;
                    final isEndpoint = index == start || index == end;
                    return _VerseCell(
                      number: index + 1,
                      filled: isEndpoint,
                      inRange: inRange && !isEndpoint,
                      primary: primary,
                      onSurface: onSurface,
                      onTap: () => _onTap(index),
                    );
                  },
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  24,
                  8,
                  24,
                  MediaQuery.paddingOf(context).bottom + 16,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: hasRange
                        ? () => Navigator.pop(
                              context,
                              (start: start, end: end),
                            )
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      disabledBackgroundColor:
                          onSurface.withValues(alpha: 0.08),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      l10n.repeatVersesConfirm,
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.w700,
                        color: hasRange
                            ? Colors.white
                            : onSurface.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VerseCell extends StatelessWidget {
  final int number;
  final bool filled;
  final bool inRange;
  final Color primary;
  final Color onSurface;
  final VoidCallback onTap;

  const _VerseCell({
    required this.number,
    required this.filled,
    required this.inRange,
    required this.primary,
    required this.onSurface,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (filled) {
      bg = primary;
      fg = Colors.white;
    } else if (inRange) {
      bg = primary.withValues(alpha: 0.18);
      fg = onSurface;
    } else {
      bg = onSurface.withValues(alpha: 0.04);
      fg = onSurface;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: filled || inRange
                  ? primary.withValues(alpha: filled ? 1 : 0.35)
                  : onSurface.withValues(alpha: 0.08),
            ),
          ),
          child: Center(
            child: Text(
              '$number',
              style: GoogleFonts.montserrat(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
