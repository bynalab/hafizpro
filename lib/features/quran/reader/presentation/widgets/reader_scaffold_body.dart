import 'package:flutter/material.dart';

/// Shared reader scaffold colors and column layout (top bar + body).
class ReaderScaffoldBody extends StatelessWidget {
  const ReaderScaffoldBody({
    super.key,
    required this.isDark,
    required this.topBar,
    required this.body,
  });

  final bool isDark;
  final Widget topBar;
  final Widget body;

  static Color contentBackground(bool isDark) =>
      isDark ? const Color(0xFF0E0E0E) : const Color(0xFFF9FAFB);

  @override
  Widget build(BuildContext context) {
    final bg = isDark
        ? Theme.of(context).scaffoldBackgroundColor
        : const Color(0xFFF9FAFB);

    return Scaffold(
      backgroundColor: bg,
      body: Column(
        children: [
          topBar,
          Expanded(child: body),
        ],
      ),
    );
  }
}
