import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/settings/sheets/reciter_picker_sheet.dart';
import 'package:hafiz_test/tv/tv_device.dart';
import 'package:hafiz_test/tv/widgets/tv_text_field.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  tearDown(() {
    DeviceTraits.current = const DeviceTraits();
  });

  Future<void> pumpSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => const ReciterPickerSheet(selected: null)
                .openBottomSheet(context),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('TV sheet uses the TV text field', (tester) async {
    DeviceTraits.current = const DeviceTraits(
      isTelevision: true,
      hasMicrophone: false,
      hasTouchscreen: false,
    );
    await pumpSheet(tester);

    expect(find.byType(TvTextField), findsOneWidget);
  });

  testWidgets('phone sheet uses a normal text field', (tester) async {
    await pumpSheet(tester);

    expect(find.byType(TvTextField), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.focusNode, isNull);
    expect(field.onTap, isNull);
  });
}
