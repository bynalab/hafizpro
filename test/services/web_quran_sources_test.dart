import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/services/quran_search_service.dart';
import 'package:hafiz_test/services/quran_sources_factory_web.dart';
import 'package:mocktail/mocktail.dart';

import '../test_helper.dart';

void main() {
  late MockNetworkServices network;
  late NetworkSurahSource source;
  late QuranSearchService search;

  /// Surahs downloaded so far, including repeats.
  late List<int> downloaded;
  late Set<int> failing;

  setUp(() {
    downloaded = [];
    failing = {};
    network = MockNetworkServices();
    when(() => network.get(any())).thenAnswer((call) async {
      final url = call.positionalArguments.first as String;
      final number = int.parse(RegExp(r'surah/(\d+)/').firstMatch(url)![1]!);
      downloaded.add(number);
      await Future<void>.delayed(Duration.zero);
      final options = RequestOptions(path: url);
      if (failing.contains(number)) {
        throw DioException(requestOptions: options);
      }
      return Response(
        requestOptions: options,
        data: {
          'data': {
            'number': number,
            'ayahs': [
              {
                'number': number,
                'numberInSurah': 1,
                'text': number == 112 ? 'قل هو الله احد' : 'نص',
                'juz': 1,
                'manzil': 1,
                'page': 1,
                'ruku': 1,
                'hizbQuarter': 1,
              },
            ],
          },
        },
      );
    });

    source = NetworkSurahSource(
      networkServices: network,
      storageServices: MockIStorageService(),
    );
    search = QuranSearchService.network(loadSurah: source.getArabicText);
  });

  test('a reader opened while the finder loads shares its download', () async {
    final loading = search.init();
    final surah = await source.getSurah(1);
    await loading;
    await source.getSurah(112);

    expect(surah.number, 1);
    expect(downloaded, hasLength(114));
    expect(downloaded.toSet(), hasLength(114));
  });

  test('opening the finder twice waits for the same load', () async {
    await Future.wait([search.init(), search.init()]);
    await search.init();

    expect(downloaded, hasLength(114));
    expect(search.search('قل هو الله').first.surahNumber, 112);
  });

  test('a surah that failed is downloaded again next time', () async {
    failing = {112};
    await search.init();
    expect(downloaded.where((n) => n == 1), hasLength(1));

    failing = {};
    downloaded.clear();
    await search.init();

    expect(downloaded, [112]);
    expect(search.search('قل هو الله').first.surahNumber, 112);
  });
}
