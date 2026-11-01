import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/tv/widgets/tv_text_field.dart';

void main() {
  Future<void> pumpField(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      shortcuts: {
        ...WidgetsApp.defaultShortcuts,
        const SingleActivator(LogicalKeyboardKey.select):
            const ActivateIntent(),
        const SingleActivator(LogicalKeyboardKey.enter): const ActivateIntent(),
      },
      home: Scaffold(
        body: Column(
          children: [
            const TvTextField(
              decoration: InputDecoration(hintText: 'Search'),
            ),
            TextButton(onPressed: () {}, child: const Text('next')),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('arrow highlights the field and OK opens it', (tester) async {
    await pumpField(tester);

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode!.hasFocus, isFalse);

    var steps = 0;
    while (
        FocusManager.instance.primaryFocus?.debugLabel != 'tv-text-highlight') {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(++steps, lessThan(6));
    }
    expect(field.focusNode!.hasFocus, isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(field.focusNode!.hasFocus, isFalse);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      isNot('tv-text-highlight'),
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'tv-text-highlight',
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(field.focusNode!.hasFocus, isTrue);

    tester.view.physicalSize = const Size(1920, 1081);
    await tester.pump();
    expect(field.focusNode!.hasFocus, isTrue);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();
    expect(field.focusNode!.hasFocus, isTrue);

    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pump();
    expect(field.focusNode!.hasFocus, isFalse);
    expect(
      FocusManager.instance.primaryFocus?.debugLabel,
      'tv-text-highlight',
    );
  });

  testWidgets('a tap focuses the field', (tester) async {
    await pumpField(tester);

    await tester.tap(find.byType(TextField));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
  });
}
