import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Turns the pages of [child], a horizontal [PageView] with selectable text.
///
/// On Android selectable text takes a quick swipe before the [PageView] can.
/// This sits on top, so it gets the swipe first. Taps, holding to select text
/// and vertical scrolling still reach the page.
class PageSwipeArea extends StatefulWidget {
  const PageSwipeArea({
    super.key,
    required this.controller,
    required this.child,
  });

  final PageController controller;
  final Widget child;

  @override
  State<PageSwipeArea> createState() => _PageSwipeAreaState();
}

class _PageSwipeAreaState extends State<PageSwipeArea> {
  Drag? _drag;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            // Leaves out the mouse, which selects text.
            supportedDevices: ScrollConfiguration.of(context).dragDevices,
            onHorizontalDragStart: (details) => _drag =
                widget.controller.position.drag(details, () => _drag = null),
            onHorizontalDragUpdate: (details) => _drag?.update(details),
            onHorizontalDragEnd: (details) => _drag?.end(details),
            onHorizontalDragCancel: () => _drag?.cancel(),
          ),
        ),
      ],
    );
  }
}
