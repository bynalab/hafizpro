import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

final readingPlaceRepositoryProvider = Provider<ReadingPlaceRepository>(
  (ref) => ReadingPlaceRepository(getIt<IStorageService>()),
);

/// Where reading stopped, in either reader. Keeps a few older places, so that
/// removing one that was only looked at brings back the one before it.
class ReadingPlaceRepository {
  const ReadingPlaceRepository(this._storage);

  /// Leaving a reader sooner than this doesn't count as reading. Shorter for a
  /// surah that takes less time to read.
  static Duration shortestVisit(int verseCount) =>
      Duration(milliseconds: min(10000, verseCount * 1500));

  static const _key = 'reading_places';
  static const _maxPlaces = 5;

  final IStorageService _storage;

  /// Newest first.
  List<ReadingPlace> _getAll() {
    final saved = _storage.getString(_key);
    if (saved == null) return [];
    return [
      for (final place in jsonDecode(saved) as List)
        ReadingPlace.fromJson(place as Map<String, dynamic>),
    ];
  }

  ReadingPlace? get() => _getAll().firstOrNull;

  Future<void> save(ReadingPlace place) => _saveAll([
        place,
        ..._getAll().where((older) => !place.continues(older)),
      ]);

  Future<void> removeNewest() => _saveAll(_getAll().skip(1));

  Future<void> _saveAll(Iterable<ReadingPlace> places) => _storage.setString(
        _key,
        jsonEncode([
          for (final place in places.take(_maxPlaces)) place.toJson(),
        ]),
      );
}
