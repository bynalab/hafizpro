import 'dart:async';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/services/surah_source.dart';
import 'package:hafiz_test/services/tarteel_audio_resolver.dart';
import 'package:hafiz_test/data/reciters.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path_provider/path_provider.dart';

import '../test_helper.dart';

class MockFileDownloader extends Mock implements FileDownloader {}

class MockSurahSource extends Mock implements SurahSource {}

void main() {
  const verseReciter = 'ar.alafasy';
  final surahReciter = reciters.map((reciter) => reciter.identifier).firstWhere(
      (id) => TarteelAudioResolver.modeFor(id) == TarteelMode.surah);

  late MockFileDownloader downloader;
  late AudioDownloadService service;
  late bool online;

  /// What the phone does with the files it is asked for.
  late Future<Batch> Function(
    List<DownloadTask> tasks,
    TaskStatusCallback onStatus,
    TaskProgressCallback onProgress,
  ) phone;

  AudioDownloadService open() => AudioDownloadService(
        downloader: downloader,
        isOnline: () async => online,
      );

  Future<File> fileFor(String reciterId, String name) async {
    final documents = await getApplicationDocumentsDirectory();
    return File('${documents.path}/audio/$reciterId/$name');
  }

  Future<void> save(String reciterId, List<String> names) async {
    for (final name in names) {
      final file = await fileFor(reciterId, name);
      await file.create(recursive: true);
    }
  }

  /// Saves [tasks] except those named in [failing].
  Future<Batch> deliver(
    List<DownloadTask> tasks, {
    Set<String> failing = const {},
  }) async {
    final batch = Batch(tasks, null);
    for (final task in tasks) {
      if (failing.contains(task.filename)) {
        batch.results[task] = TaskStatus.failed;
      } else {
        await save(task.directory.split('/').last, [task.filename]);
        batch.results[task] = TaskStatus.complete;
      }
    }
    return batch;
  }

  setUpAll(() => registerFallbackValue(<DownloadTask>[]));

  setUp(() async {
    await setupTestStorage();
    online = true;
    phone = (tasks, _, __) => deliver(tasks);

    downloader = MockFileDownloader();
    when(() => downloader.cancelTasksWithIds(any()))
        .thenAnswer((_) async => true);
    when(() => downloader.cancelTaskWithId(any()))
        .thenAnswer((_) async => true);
    when(() => downloader.downloadBatch(
          any(),
          taskStatusCallback: any(named: 'taskStatusCallback'),
          taskProgressCallback: any(named: 'taskProgressCallback'),
        )).thenAnswer((call) => phone(
          call.positionalArguments.first as List<DownloadTask>,
          call.namedArguments[#taskStatusCallback] as TaskStatusCallback,
          call.namedArguments[#taskProgressCallback] as TaskProgressCallback,
        ));

    final source = MockSurahSource();
    when(() => source.getSurah(any())).thenAnswer((call) async {
      final number = call.positionalArguments.first as int;
      return Surah(
        number: number,
        ayahs: [
          for (var n = 1; n <= surahList[number - 1].numberOfAyahs; n++)
            Ayah(number: n, numberInSurah: n),
        ],
      );
    });
    GetIt.instance.registerSingleton<SurahSource>(source);
    addTearDown(GetIt.instance.reset);

    service = open();
  });

  test('finds surahs saved before, and leaves out half-saved ones', () async {
    await save(verseReciter, [
      for (var n = 1; n <= 3; n++) '108_$n.mp3',
      for (var n = 1; n <= 3; n++) '112_$n.mp3',
      '1.mp3',
      'notes.txt',
    ]);
    await save(surahReciter, ['1.mp3', '2_1.mp3']);

    await service.loadDownloads(verseReciter);
    await service.loadDownloads(surahReciter);

    // Surah 112 has four verses.
    expect(service.completedDownloads.value, {
      AudioDownloadService.keyFor(108, verseReciter),
      AudioDownloadService.keyFor(1, surahReciter),
    });
  });

  test('a finished surah is found again after a restart', () async {
    expect(await service.downloadSurah(108, verseReciter), isTrue);
    expect(await service.isSurahDownloaded(108, verseReciter), isTrue);
    expect(service.downloadProgress.value, isEmpty);

    expect(await open().isSurahDownloaded(108, verseReciter), isTrue);
  });

  test('downloads one file for a reciter with whole surahs', () async {
    expect(await service.downloadSurah(2, surahReciter), isTrue);

    expect(await (await fileFor(surahReciter, '2.mp3')).exists(), isTrue);
    expect(await service.isSurahDownloaded(2, surahReciter), isTrue);
  });

  test('progress covers the whole surah', () async {
    final seen = <double>[];
    final key = AudioDownloadService.keyFor(112, verseReciter);
    service.downloadProgress.addListener(() {
      final progress = service.downloadProgress.value[key];
      if (progress != null) seen.add(progress);
    });
    phone = (tasks, _, onProgress) {
      onProgress(TaskProgressUpdate(tasks[0], 1));
      onProgress(TaskProgressUpdate(tasks[1], 0.5));
      onProgress(TaskProgressUpdate(tasks[2], -1));
      return deliver(tasks);
    };

    await service.downloadSurah(112, verseReciter);

    expect(seen, [0, 0.25, 0.375]);
  });

  test('a failed download says so, and trying again gets only the rest',
      () async {
    phone = (tasks, _, __) => deliver(tasks, failing: {'112_3.mp3'});
    expect(await service.downloadSurah(112, verseReciter), isFalse);
    expect(await service.isSurahDownloaded(112, verseReciter), isFalse);

    var asked = <String>[];
    phone = (tasks, _, __) {
      asked = [for (final task in tasks) task.filename];
      return deliver(tasks);
    };
    expect(await service.downloadSurah(112, verseReciter), isTrue);
    expect(asked, ['112_3.mp3']);
  });

  test('fails right away without internet', () async {
    online = false;

    expect(await service.downloadSurah(112, verseReciter), isFalse);
    verifyNever(() => downloader.downloadBatch(
          any(),
          taskStatusCallback: any(named: 'taskStatusCallback'),
          taskProgressCallback: any(named: 'taskProgressCallback'),
        ));
  });

  test('a reciter without audio fails instead of looking finished', () async {
    expect(await service.downloadSurah(112, 'unknown'), isFalse);
    expect(service.completedDownloads.value, isEmpty);
  });

  test('starting twice downloads once', () async {
    var started = 0;
    phone = (tasks, _, __) {
      started++;
      return deliver(tasks);
    };

    final results = await Future.wait([
      service.downloadSurah(112, verseReciter),
      service.downloadSurah(112, verseReciter),
    ]);

    expect(results, [true, true]);
    expect(started, 1);
  });

  test('cancelling stops verses that start late and removes the files',
      () async {
    final started = Completer<void>();
    final cancelled = Completer<void>();
    when(() => downloader.cancelTasksWithIds(any())).thenAnswer((_) async {
      cancelled.complete();
      return true;
    });
    phone = (tasks, onStatus, _) async {
      await save(verseReciter, [tasks.first.filename]);
      started.complete();
      await cancelled.future;
      onStatus(TaskStatusUpdate(tasks.last, TaskStatus.enqueued));
      return Batch(tasks, null)
        ..results.addAll({
          for (final task in tasks) task: TaskStatus.canceled,
          tasks.first: TaskStatus.complete,
        });
    };

    final result = service.downloadSurah(112, verseReciter);
    await started.future;
    await service.cancelDownload(112, verseReciter);

    // Not a failure: the person asked for it.
    expect(await result, isTrue);
    verify(() => downloader.cancelTaskWithId(any())).called(1);
    expect(await (await fileFor(verseReciter, '112_1.mp3')).exists(), isFalse);
    expect(await service.isSurahDownloaded(112, verseReciter), isFalse);
    expect(service.downloadProgress.value, isEmpty);
  });

  test('cancelling clears the progress at once, and downloading again waits',
      () async {
    final started = Completer<void>();
    final stopped = Completer<void>();
    late TaskProgressCallback lateProgress;
    late List<DownloadTask> firstTasks;
    phone = (tasks, _, onProgress) async {
      firstTasks = tasks;
      lateProgress = onProgress;
      started.complete();
      await stopped.future;
      return deliver(tasks);
    };

    final first = service.downloadSurah(112, verseReciter);
    await started.future;
    final cancelling = service.cancelDownload(112, verseReciter);
    expect(service.downloadProgress.value, isEmpty);

    // Verses still finishing don't bring the ring back.
    lateProgress(TaskProgressUpdate(firstTasks.first, 1));
    expect(service.downloadProgress.value, isEmpty);

    var asked = 0;
    phone = (tasks, _, __) {
      asked = tasks.length;
      return deliver(tasks);
    };
    final second = service.downloadSurah(112, verseReciter);
    await pumpEventQueue();
    expect(asked, 0);
    expect(service.downloadProgress.value, hasLength(1));

    stopped.complete();
    await cancelling;
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(asked, 4);
    expect(await service.isSurahDownloaded(112, verseReciter), isTrue);
    expect(await (await fileFor(verseReciter, '112_4.mp3')).exists(), isTrue);
    expect(service.downloadProgress.value, isEmpty);
  });

  test('cancelling after it finished keeps the surah', () async {
    await service.downloadSurah(112, verseReciter);
    await service.cancelDownload(112, verseReciter);

    expect(await service.isSurahDownloaded(112, verseReciter), isTrue);
  });

  test('deleting removes one surah for one reciter', () async {
    await service.downloadSurah(1, verseReciter);
    await service.downloadSurah(112, verseReciter);
    await service.downloadSurah(1, surahReciter);

    await service.deleteSurah(1, verseReciter);

    expect(service.completedDownloads.value, {
      AudioDownloadService.keyFor(112, verseReciter),
      AudioDownloadService.keyFor(1, surahReciter),
    });
    expect(await (await fileFor(verseReciter, '1_1.mp3')).exists(), isFalse);
    expect(await (await fileFor(verseReciter, '112_1.mp3')).exists(), isTrue);
  });
}
