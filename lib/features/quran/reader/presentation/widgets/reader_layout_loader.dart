import 'package:flutter/material.dart';

/// Shown for the moment a page layout needs to get ready.
class ReaderLayoutLoader extends StatelessWidget {
  const ReaderLayoutLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 28,
        height: 28,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
