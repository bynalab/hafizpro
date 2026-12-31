import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/util/internet_checker.dart';

void main() {
  /// Answers after [delay], or never when it is null.
  Future<String> startServer(Duration? delay) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) async {
      if (delay == null) return;
      await Future<void>.delayed(delay);
      await request.response.close();
    });
    return 'http://127.0.0.1:${server.port}';
  }

  test('one host that answers is enough, even slowly', () async {
    final urls = [
      await startServer(null),
      await startServer(const Duration(seconds: 4)),
    ];

    expect(await isAnyReachable(urls), isTrue);
  });

  test('no answer in time means offline', () async {
    final urls = [await startServer(null)];

    expect(
      await isAnyReachable(urls, timeout: const Duration(milliseconds: 200)),
      isFalse,
    );
  });

  test('hosts that cannot be reached mean offline at once', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final url = 'http://127.0.0.1:${server.port}';
    await server.close(force: true);

    expect(await isAnyReachable([url, url]), isFalse);
  }, timeout: const Timeout(Duration(seconds: 5)));
}
