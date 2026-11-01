import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hafiz_test/tv/tv_theme.dart';

/// A text field for the D-pad. Arrow keys highlight it. OK or a tap opens the
/// keyboard, and closing the keyboard returns to the highlight.
class TvTextField extends StatefulWidget {
  final TextEditingController? controller;
  final InputDecoration? decoration;
  final TextStyle? style;
  final TextInputAction? textInputAction;

  const TvTextField({
    super.key,
    this.controller,
    this.decoration,
    this.style,
    this.textInputAction,
  });

  @override
  State<TvTextField> createState() => _TvTextFieldState();
}

class _TvTextFieldState extends State<TvTextField> with WidgetsBindingObserver {
  static const _highlightLabel = 'tv-text-highlight';

  final _highlight = FocusNode(debugLabel: _highlightLabel);
  final _field = FocusNode(
    debugLabel: 'tv-text-field',
    skipTraversal: true,
    canRequestFocus: false,
  );

  bool _editing = false;
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    _field
      ..addListener(_onFieldFocusChanged)
      ..onKeyEvent = _onFieldKey;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _field.dispose();
    _highlight.dispose();
    super.dispose();
  }

  void _open() {
    if (_editing) return;
    setState(() => _editing = true);
    // Wait until the OK or Enter key is finished. Focusing in that same key
    // event submits the field and drops focus before typing can start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editing) return;
      _field
        ..skipTraversal = false
        ..canRequestFocus = true
        ..requestFocus();
    });
  }

  KeyEventResult _onFieldKey(FocusNode node, KeyEvent event) {
    if (!_editing || event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.escape &&
        key != LogicalKeyboardKey.goBack &&
        key != LogicalKeyboardKey.browserBack) {
      return KeyEventResult.ignored;
    }
    node.unfocus();
    return KeyEventResult.handled;
  }

  /// Back closes the keyboard but leaves the field focused. Drop that focus
  /// only after the keyboard inset has opened and then gone, so the inset
  /// event that shows the keyboard does not immediately unfocus the field.
  @override
  void didChangeMetrics() {
    if (!_editing || !mounted) return;
    final inset = View.of(context).viewInsets.bottom;
    if (inset > 0) {
      _keyboardOpen = true;
      return;
    }
    if (!_keyboardOpen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_editing || !_keyboardOpen) return;
      if (View.of(context).viewInsets.bottom == 0) {
        _keyboardOpen = false;
        _field.unfocus();
      }
    });
  }

  void _onFieldFocusChanged() {
    if (!_editing || _field.hasFocus) return;
    _editing = false;
    _keyboardOpen = false;
    _field
      ..canRequestFocus = false
      ..skipTraversal = true;
    if (!mounted) return;
    setState(() {});
    _highlight.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final highlighted = _highlight.hasFocus && !_editing;
    return FocusableActionDetector(
      focusNode: _highlight,
      onFocusChange: (_) => setState(() {}),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _open();
            return null;
          },
        ),
      },
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: highlighted ? TvPalette.focus : Colors.transparent,
            width: 3,
          ),
        ),
        child: TextField(
          controller: widget.controller,
          focusNode: _field,
          onTap: _open,
          textInputAction: widget.textInputAction,
          decoration: widget.decoration,
          style: widget.style,
        ),
      ),
    );
  }
}
