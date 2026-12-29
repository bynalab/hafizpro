import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/model/reading_place.model.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

final readingPlaceRepositoryProvider = Provider<ReadingPlaceRepository>(
  (ref) => ReadingPlaceRepository(getIt<IStorageService>()),
);

/// Where reading last stopped, in either reader.
class ReadingPlaceRepository {
  const ReadingPlaceRepository(this._storage);

  final IStorageService _storage;

  static const _key = 'reading_place';

  ReadingPlace? get() {
    final saved = _storage.getString(_key);
    return saved == null ? null : ReadingPlace.fromJson(jsonDecode(saved));
  }

  Future<void> save(ReadingPlace place) =>
      _storage.setString(_key, jsonEncode(place.toJson()));
}
