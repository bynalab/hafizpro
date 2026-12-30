import 'dart:math';

import 'package:flutter/material.dart';
import 'package:hafiz_test/features/quran/reader/presentation/reading_progress_controller.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Tells [controller] how much of a verse is showing. Must be inside a list or
/// a scrolling page.
class VerseReadDetector extends StatelessWidget {
  const VerseReadDetector({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  final ReadingProgressController? controller;

  /// The verse, as an index in [ReadingProgressController.verses].
  final int index;
  final Widget child;

  double _visibleFraction(BuildContext context, VisibilityInfo info) {
    if (!context.mounted || info.size.isEmpty) return 0;

    final page = Scrollable.of(context).position.viewportDimension;
    final Size(:width, :height) = info.visibleBounds.size;
    return width * height / (info.size.width * min(info.size.height, page));
  }

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return child;

    return VisibilityDetector(
      // These keys are shared by the whole app, so another reader's verses
      // must not have the same ones.
      key: ValueKey((controller, index)),
      onVisibilityChanged: (info) => controller.onVerseVisibilityChanged(
        index,
        _visibleFraction(context, info),
      ),
      child: child,
    );
  }
}
