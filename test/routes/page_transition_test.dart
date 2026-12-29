import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/theme/app_theme.dart';

class _EmptyPage extends StatelessWidget {
  const _EmptyPage();

  @override
  Widget build(BuildContext context) => const Scaffold();
}

class _TwoPageRouter extends RootStackRouter {
  @override
  RouteType get defaultRouteType => AppRouter().defaultRouteType;

  @override
  List<AutoRoute> get routes => [
        NamedRouteDef(
          name: 'First',
          path: '/',
          builder: (_, __) => const _EmptyPage(),
        ),
        NamedRouteDef(
          name: 'Second',
          path: '/second',
          builder: (_, __) => const _EmptyPage(),
        ),
      ];
}

void main() {
  // auto_route 11.2.0 drew page changes with a different theme from ours, so
  // the screen flashed white between two dark pages.
  testWidgets('dark pages stay dark while opening and closing', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final screenKey = GlobalKey();
    final router = _TwoPageRouter();

    await tester.pumpWidget(
      RepaintBoundary(
        key: screenKey,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          routerConfig: router.config(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<int> middlePixelBrightness() async {
      final boundary = screenKey.currentContext!.findRenderObject()!
          as RenderRepaintBoundary;
      final brightness = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes =
            await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
        final middle =
            (image.width * (image.height ~/ 2) + image.width ~/ 2) * 4;
        image.dispose();
        return bytes!.getUint8(middle);
      });
      return brightness!;
    }

    Future<int> brightestFrame() async {
      var brightest = 0;
      await tester.pump();
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 40));
        final brightness = await middlePixelBrightness();
        if (brightness > brightest) brightest = brightness;
      }
      await tester.pumpAndSettle();
      return brightest;
    }

    router.pushPath('/second');
    expect(await brightestFrame(), lessThan(40));
    expect(router.current.name, 'Second');

    router.maybePop();
    expect(await brightestFrame(), lessThan(40));
    expect(router.current.name, 'First');

    debugDefaultTargetPlatformOverride = null;
  });
}
