import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Google is blocked in some countries, so the host of most reciters counts
/// too.
const _hosts = [
  'https://www.google.com/generate_204',
  'https://audio-cdn.tarteel.ai/quran/alafasy/001001.mp3',
];

class NoInternetException implements Exception {}

Future<bool> hasInternetConnection() async {
  try {
    final result = await Connectivity().checkConnectivity();

    // connectivity_plus returns a List<ConnectivityResult> (supports multi).
    // If `none` is present, treat as offline.
    if (result.contains(ConnectivityResult.none)) return false;

    // Web: keep it simple. Browser connectivity is not reliably probeable due to
    // CORS, captive portals, etc. If a network is present, allow the attempt.
    if (kIsWeb) return true;

    return await isAnyReachable(_hosts);
  } catch (_) {
    return false;
  }
}

/// Whether any of [urls] answers. Being offline usually fails at once, so the
/// long [timeout] is for slow connections.
Future<bool> isAnyReachable(
  List<String> urls, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final dio = Dio(
    BaseOptions(responseType: ResponseType.plain, validateStatus: (_) => true),
  );
  final answers = Stream.fromFutures([
    for (final url in urls)
      dio.head<void>(url).then((_) => true, onError: (_) => false),
  ]);

  try {
    return await answers
        .firstWhere((answered) => answered, orElse: () => false)
        .timeout(timeout, onTimeout: () => false);
  } finally {
    dio.close(force: true);
  }
}
