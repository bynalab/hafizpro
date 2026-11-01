import 'package:flutter/material.dart';
import 'package:hafiz_test/tv/tv_theme.dart';

/// A D-pad target: shows a gold focus ring, activates on OK/Select/Enter (and
/// on tap, for touch TVs and phones), and scrolls itself into view on focus.
class TvFocusable extends StatefulWidget {
  final Widget Function(BuildContext context, bool focused) builder;
  final VoidCallback? onSelect;
  final ValueChanged<bool>? onFocusChange;
  final FocusNode? focusNode;
  final bool autofocus;
  final BorderRadius borderRadius;
  final double focusScale;
  final String? semanticLabel;

  /// Where the item settles when scrolled into view (0 = top, 0.5 = centre).
  final double scrollAlignment;

  const TvFocusable({
    super.key,
    required this.builder,
    this.onSelect,
    this.onFocusChange,
    this.focusNode,
    this.autofocus = false,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.focusScale = 1.04,
    this.semanticLabel,
    this.scrollAlignment = 0.5,
  });

  @override
  State<TvFocusable> createState() => _TvFocusableState();
}

class _TvFocusableState extends State<TvFocusable> {
  bool _focused = false;

  void _handleFocus(bool focused) {
    if (_focused == focused) return;
    setState(() => _focused = focused);
    widget.onFocusChange?.call(focused);
    if (focused) {
      Scrollable.ensureVisible(
        context,
        alignment: widget.scrollAlignment,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final onSelect = widget.onSelect;
    return Semantics(
      button: onSelect != null,
      label: widget.semanticLabel,
      child: FocusableActionDetector(
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        onFocusChange: _handleFocus,
        actions: {
          if (onSelect != null)
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                onSelect();
                return null;
              },
            ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onSelect,
          child: AnimatedScale(
            scale: _focused ? widget.focusScale : 1,
            duration: const Duration(milliseconds: 140),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              decoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                border: Border.all(
                  color: _focused ? TvPalette.focus : Colors.transparent,
                  width: 3,
                ),
                boxShadow: _focused
                    ? [
                        BoxShadow(
                          color: TvPalette.focus.withValues(alpha: 0.35),
                          blurRadius: 18,
                        ),
                      ]
                    : const [],
              ),
              child: ClipRRect(
                borderRadius: widget.borderRadius,
                child: widget.builder(context, _focused),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact icon + label action used in TV headers and the reader rail.
class TvActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onSelect;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool active;

  const TvActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onSelect,
    this.autofocus = false,
    this.focusNode,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      focusNode: focusNode,
      onSelect: onSelect,
      semanticLabel: label,
      focusScale: 1.03,
      borderRadius: const BorderRadius.all(Radius.circular(14)),
      builder: (context, focused) {
        final fg = focused ? TvPalette.background : TvPalette.textPrimary;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: focused
              ? TvPalette.accent
              : (active ? TvPalette.brand : TvPalette.card),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: fg),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: fg,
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
