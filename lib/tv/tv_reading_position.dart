import 'package:hafiz_test/services/storage/abstract_storage_service.dart';

/// Where the TV reader was last left, so the home screen can offer to resume.
class TvReadingPosition {
  static const String _surahKey = 'tv_last_read_surah_v1';
  static const String _ayahKey = 'tv_last_read_ayah_v1';

  final int surahNumber;
  final int ayahNumber;

  const TvReadingPosition(this.surahNumber, this.ayahNumber);

  static TvReadingPosition? load(IStorageService storage) {
    final surah = storage.getInt(_surahKey);
    final ayah = storage.getInt(_ayahKey);
    if (surah == null || surah < 1 || surah > 114) return null;
    return TvReadingPosition(surah, (ayah ?? 1) < 1 ? 1 : ayah ?? 1);
  }

  Future<void> save(IStorageService storage) async {
    await storage.setInt(_surahKey, surahNumber);
    await storage.setInt(_ayahKey, ayahNumber);
  }
}
