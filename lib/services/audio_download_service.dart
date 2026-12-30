import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/services/surah_source.dart';
import 'package:hafiz_test/services/tarteel_audio_resolver.dart';
import 'package:hafiz_test/util/internet_checker.dart';
import 'package:hafiz_test/util/tarteel_audio.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps surah audio on the phone, separately for each reciter.
///
/// Files are in `<documents>/audio/<reciterId>/`: `2.mp3` for a whole surah,
/// or `2_5.mp3` for one verse, depending on the reciter.
///
/// There are no phone notifications: the downloader handles them verse by
/// verse, so a long surah's would run more than a minute behind.
class AudioDownloadService {
  AudioDownloadService({
    FileDownloader? downloader,
    Future<bool> Function() isOnline = hasInternetConnection,
  })  : _givenDownloader = downloader,
        _isOnline = isOnline;

  final FileDownloader? _givenDownloader;
  final Future<bool> Function() _isOnline;

  late final FileDownloader _downloader = _givenDownloader ?? FileDownloader();

  static final _fileName = RegExp(r'^(\d+)(?:_(\d+))?\.mp3$');

  /// From 0 to 1 for each surah being downloaded, by [keyFor].
  final ValueNotifier<Map<String, double>> downloadProgress = ValueNotifier({});

  /// Surahs that are fully on the phone, by [keyFor]. Only covers reciters
  /// passed to [loadDownloads].
  final ValueNotifier<Set<String>> completedDownloads = ValueNotifier({});

  final Map<String, Future<void>> _loads = {};
  final Map<String, _Download> _running = {};

  static String keyFor(int surahNumber, String reciterId) =>
      '${surahNumber}_$reciterId';

  /// Finds what is already on the phone for [reciterId]. Reads the folder the
  /// first time only.
  Future<void> loadDownloads(String reciterId) async {
    if (kIsWeb) return;
    await (_loads[reciterId] ??= _readFolder(reciterId));
  }

  Future<void> _readFolder(String reciterId) async {
    final mode = TarteelAudioResolver.modeFor(reciterId);
    final wholeSurahs = <int>{};
    final verseCounts = <int, int>{};

    for (final (:surah, :verse, file: _) in await _savedFiles(reciterId)) {
      if (verse == null) {
        wholeSurahs.add(surah);
      } else {
        verseCounts[surah] = (verseCounts[surah] ?? 0) + 1;
      }
    }

    completedDownloads.value = {
      ...completedDownloads.value,
      for (final surah in surahList)
        if (switch (mode) {
          TarteelMode.surah => wholeSurahs.contains(surah.number),
          TarteelMode.verse =>
            (verseCounts[surah.number] ?? 0) >= surah.numberOfAyahs,
          TarteelMode.none => false,
        })
          keyFor(surah.number, reciterId),
    };
  }

  Future<List<({int surah, int? verse, File file})>> _savedFiles(
    String reciterId,
  ) async {
    final folder = Directory(await _folderPath(reciterId));
    if (!await folder.exists()) return [];

    final saved = <({int surah, int? verse, File file})>[];
    await for (final file in folder.list()) {
      if (file is! File) continue;
      final match = _fileName.firstMatch(file.uri.pathSegments.last);
      if (match == null) continue;
      saved.add((
        surah: int.parse(match[1]!),
        verse: int.tryParse(match[2] ?? ''),
        file: file,
      ));
    }
    return saved;
  }

  Future<String> _folderPath(String reciterId) async {
    final documents = await getApplicationDocumentsDirectory();
    return '${documents.path}/audio/$reciterId';
  }

  String _nameOf(int surahNumber, {int? ayahNumber}) => ayahNumber == null
      ? '$surahNumber.mp3'
      : '${surahNumber}_$ayahNumber.mp3';

  /// Where the audio is on the phone, or null when it isn't there.
  Future<String?> getLocalAudioUrlIfExists(
    String reciterId,
    int surahNumber, {
    int? ayahNumber,
  }) async {
    // Browsers have no downloads folder, so nothing is ever stored there.
    if (kIsWeb) return null;

    final folder = await _folderPath(reciterId);
    final path = '$folder/${_nameOf(surahNumber, ayahNumber: ayahNumber)}';
    return await File(path).exists() ? Uri.file(path).toString() : null;
  }

  Future<bool> isSurahDownloaded(int surahNumber, String reciterId) async {
    await loadDownloads(reciterId);
    return completedDownloads.value.contains(keyFor(surahNumber, reciterId));
  }

  /// Returns false only when the download failed. What did arrive is kept, so
  /// trying again carries on from there.
  Future<bool> downloadSurah(int surahNumber, String reciterId) {
    final key = keyFor(surahNumber, reciterId);
    final running = _running[key];
    if (running != null && !running.cancelled) return running.result;

    final download = _running[key] = _Download();
    _setProgress(key, 0);
    return download.result =
        _download(download, surahNumber, reciterId, cancelledBefore: running);
  }

  Future<bool> _download(
    _Download download,
    int surahNumber,
    String reciterId, {
    _Download? cancelledBefore,
  }) async {
    final key = keyFor(surahNumber, reciterId);

    try {
      // It still has files to remove, which must not be the new ones.
      await cancelledBefore?.result;

      final succeeded = await _getMissing(download, surahNumber, reciterId);
      if (!download.cancelled) return succeeded;

      await deleteSurah(surahNumber, reciterId);
      return true;
    } finally {
      // After a cancel, a new download of this surah may have taken over.
      if (_running[key] == download) {
        _running.remove(key);
        _setProgress(key, null);
      }
    }
  }

  Future<bool> _getMissing(
    _Download download,
    int surahNumber,
    String reciterId,
  ) async {
    final key = keyFor(surahNumber, reciterId);

    try {
      await loadDownloads(reciterId);
      // Without this, Android waits for a connection and never fails.
      if (!await _isOnline()) return false;

      final files = await _filesOf(surahNumber, reciterId);
      if (files.isEmpty || files.values.any((url) => url.isEmpty)) {
        throw StateError('No audio for $reciterId');
      }
      final missing = <DownloadTask>[];
      final folder = await _folderPath(reciterId);
      for (final MapEntry(key: name, value: url) in files.entries) {
        if (await File('$folder/$name').exists()) continue;
        missing.add(DownloadTask(
          url: url,
          filename: name,
          directory: 'audio/$reciterId',
          baseDirectory: BaseDirectory.applicationDocuments,
          group: key,
          updates: Updates.statusAndProgress,
          retries: 2,
        ));
      }

      if (download.cancelled) return false;
      if (missing.isNotEmpty) {
        await _fetch(download, key, missing, files.length);
        if (download.cancelled || !download.succeeded) return false;
      }

      completedDownloads.value = {...completedDownloads.value, key};
      return true;
    } catch (e) {
      debugPrint('Error downloading surah $key: $e');
      return false;
    }
  }

  /// File names and where to get them.
  Future<Map<String, String>> _filesOf(
    int surahNumber,
    String reciterId,
  ) async {
    switch (TarteelAudioResolver.modeFor(reciterId)) {
      case TarteelMode.surah:
        return {
          _nameOf(surahNumber):
              TarteelAudio.surahUrlForReciter(reciterId, surahNumber),
        };
      case TarteelMode.verse:
        final surah = await getIt<SurahSource>().getSurah(surahNumber);
        return {
          for (final ayah in surah.ayahs)
            _nameOf(surahNumber, ayahNumber: ayah.numberInSurah):
                TarteelAudio.ayahUrlForReciter(
              reciterId,
              surahNumber,
              ayah.numberInSurah,
              ayahGlobal: ayah.number,
            ),
        };
      case TarteelMode.none:
        return {};
    }
  }

  Future<void> _fetch(
    _Download download,
    String key,
    List<DownloadTask> tasks,
    int fileCount,
  ) async {
    download.taskIds = [for (final task in tasks) task.taskId];

    final alreadyHere = fileCount - tasks.length;
    final fractions = <String, double>{};

    final batch = await _downloader.downloadBatch(
      tasks,
      taskStatusCallback: (update) {
        // Verses are handed over a few at a time, so some can start after
        // the download was cancelled.
        if (download.cancelled && update.status.isNotFinalState) {
          _downloader.cancelTaskWithId(update.task.taskId);
        }
      },
      taskProgressCallback: (update) {
        // Negative values mean failed, cancelled or waiting.
        if (download.cancelled || update.progress < 0) return;
        fractions[update.task.taskId] = update.progress;
        final done = fractions.values.fold(0.0, (sum, part) => sum + part);
        _setProgress(key, (alreadyHere + done) / fileCount);
      },
    );
    download.succeeded = batch.numSucceeded == tasks.length;
  }

  /// Stops the download and removes what had arrived. The progress goes away
  /// at once, though a long surah takes a few seconds to stop.
  Future<void> cancelDownload(int surahNumber, String reciterId) async {
    final key = keyFor(surahNumber, reciterId);
    final download = _running[key];
    // It finished while the question was on screen.
    if (download == null || download.cancelled) return;

    download.cancelled = true;
    _setProgress(key, null);
    if (download.taskIds.isNotEmpty) {
      await _downloader.cancelTasksWithIds(download.taskIds);
    }
    await download.result;
  }

  Future<void> deleteSurah(int surahNumber, String reciterId) async {
    await loadDownloads(reciterId);
    for (final saved in await _savedFiles(reciterId)) {
      if (saved.surah == surahNumber) await saved.file.delete();
    }
    completedDownloads.value = {...completedDownloads.value}
      ..remove(keyFor(surahNumber, reciterId));
  }

  /// Null removes it. Changes too small to see are skipped.
  void _setProgress(String key, double? progress) {
    final current = downloadProgress.value[key];
    if (progress != null &&
        current != null &&
        (progress * 100).floor() == (current * 100).floor()) {
      return;
    }

    downloadProgress.value = {
      for (final entry in downloadProgress.value.entries)
        if (entry.key != key) entry.key: entry.value,
      if (progress != null) key: progress,
    };
  }

  void dispose() {
    downloadProgress.dispose();
    completedDownloads.dispose();
  }
}

class _Download {
  bool cancelled = false;
  bool succeeded = false;
  List<String> taskIds = [];
  late final Future<bool> result;
}
