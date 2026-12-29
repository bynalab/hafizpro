import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/takbeer/presentation/widgets/takbeer_play_button.dart';

void main() {
  Future<void> pumpButton(
    WidgetTester tester, {
    bool isPlaying = false,
    bool isLoading = false,
    VoidCallback? onTap,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TakbeerPlayButton(
            isPlaying: isPlaying,
            isLoading: isLoading,
            pulse: const AlwaysStoppedAnimation(1.1),
            ripple: const AlwaysStoppedAnimation(0.5),
            onTap: onTap ?? () {},
          ),
        ),
      ),
    );
  }

  testWidgets('shows play, pause or a spinner', (tester) async {
    await pumpButton(tester);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await pumpButton(tester, isPlaying: true);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await pumpButton(tester, isLoading: true);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('reports taps', (tester) async {
    var taps = 0;
    await pumpButton(tester, onTap: () => taps++);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));

    expect(taps, 1);
  });
}
