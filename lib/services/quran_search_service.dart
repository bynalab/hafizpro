import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/quran_db.dart';
import 'package:hafiz_test/util/arabic_text_normalizer.dart';
import 'package:string_similarity/string_similarity.dart';

class QuranSearchResult {
  final int surahNumber;
  final int ayahNumber;
  final String originalText;
  final String normalizedText;
  final double score;

  QuranSearchResult({
    required this.surahNumber,
    required this.ayahNumber,
    required this.originalText,
    required this.normalizedText,
    this.score = 0,
  });
}

class QuranSearchService {
  final QuranDb? db;
  final Future<Surah> Function(int surahNumber)? loadSurah;

  List<QuranSearchResult> _index = [];
  Future<void>? _loading;

  /// Local SQLite index (mobile / desktop).
  QuranSearchService.db({required QuranDb this.db}) : loadSurah = null;

  /// Downloads the text (web, which has no local DB).
  QuranSearchService.network({
    required Future<Surah> Function(int surahNumber) this.loadSurah,
  }) : db = null;

  /// Loads the text to search. Safe to call again: it waits for a load that's
  /// already running, and retries surahs that failed to download.
  Future<void> init() => _loading ??= _load();

  Future<void> _load() async {
    if (db != null) {
      final rawAyahs = await db!.getAllAyahsRaw();
      _index = rawAyahs.map((ayah) {
        return QuranSearchResult(
          surahNumber: ayah.surah,
          ayahNumber: ayah.ayah,
          originalText: ayah.textAr,
          normalizedText: ArabicTextNormalizer.normalize(ayah.textAr),
        );
      }).toList();
    } else if (!await _buildIndexFromNetwork()) {
      _loading = null;
    }
  }

  static const int _concurrentDownloads = 8;

  Future<Surah?> _tryLoad(int surahNumber) async {
    try {
      return await loadSurah!(surahNumber);
    } catch (e) {
      debugPrint('QuranSearchService: surah $surahNumber failed: $e');
      return null;
    }
  }

  /// Returns whether every surah loaded.
  Future<bool> _buildIndexFromNetwork() async {
    final surahs = <Surah>[];
    for (final batch in surahList.slices(_concurrentDownloads)) {
      final loaded = await Future.wait(batch.map((s) => _tryLoad(s.number)));
      surahs.addAll(loaded.nonNulls);
    }

    _index = [
      for (final surah in surahs)
        for (final ayah in surah.ayahs)
          if (ayah.text.isNotEmpty)
            QuranSearchResult(
              surahNumber: surah.number,
              ayahNumber: ayah.numberInSurah,
              originalText: ayah.text,
              normalizedText: ArabicTextNormalizer.normalize(ayah.text),
            ),
    ];

    return surahs.length == surahList.length;
  }

  List<QuranSearchResult> search(String query) {
    if (query.trim().length < 3) return [];

    final normalizedQuery = ArabicTextNormalizer.normalize(query);
    if (normalizedQuery.isEmpty) return [];

    final List<QuranSearchResult> results = [];

    for (final item in _index) {
      double score = 0;

      // 1. Strict substring match gets high priority
      if (item.normalizedText.contains(normalizedQuery)) {
        score = 1.0;
      } else {
        // 2. Fuzzy similarity match (same logic as TestScreen)
        score = item.normalizedText.similarityTo(normalizedQuery);
      }

      if (score > 0.3) {
        results.add(QuranSearchResult(
          surahNumber: item.surahNumber,
          ayahNumber: item.ayahNumber,
          originalText: item.originalText,
          normalizedText: item.normalizedText,
          score: score,
        ));
      }
    }

    // Sort by score descending
    results.sort((a, b) => b.score.compareTo(a.score));

    // Return top 25 matches
    return results.take(25).toList();
  }
}
