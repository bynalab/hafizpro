import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_reciter_card.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/surah_download_button.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/app_messenger.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

class MockAudioCenter extends Mock implements AudioCenter {}

void main() {
  const alafasy = 'ar.alafasy';
  const sudais = 'ar.abdurrahmaansudais';
  late MockAudioDownloadService downloads;
  late MockIStorageService storage;

  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  setUp(() {
    setupTestLocator();
    addTearDown(tearDownTestLocator);

    downloads =
        GetIt.instance<AudioDownloadService>() as MockAudioDownloadService;
    when(() => downloads.downloadSurah(any(), any()))
        .thenAnswer((_) async => true);
    when(() => downloads.cancelDownload(any(), any())).thenAnswer((_) async {});
    when(() => downloads.deleteSurah(any(), any())).thenAnswer((_) async {});

    storage = GetIt.instance<IStorageService>() as MockIStorageService;
    final saved = {'download_reciter_explained': 'true'};
    var reciter = alafasy;
    when(() => storage.getString(any()))
        .thenAnswer((call) => saved[call.positionalArguments.first]);
    when(() => storage.setString(any(), any())).thenAnswer((call) async {
      saved[call.positionalArguments[0] as String] =
          call.positionalArguments[1] as String;
      return true;
    });
    when(storage.getReciterId).thenAnswer((_) => reciter);
    when(() => storage.setReciterId(any())).thenAnswer((call) async {
      reciter = call.positionalArguments.first as String;
      return true;
    });
  });

  Widget app(Widget child) {
    final audio = MockAudioCenter();
    when(audio.onReciterChanged).thenAnswer((_) async {});

    return ProviderScope(
      overrides: [audioCenterProvider.overrideWith((_) => audio)],
      child: MaterialApp(
        navigatorKey: appNavigatorKey,
        scaffoldMessengerKey: appScaffoldMessengerKey,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  Future<void> pumpButton(WidgetTester tester, {String reciter = alafasy}) =>
      tester.pumpWidget(
        app(
          Scaffold(
            body: SurahDownloadButton(surah: surahList[0], reciterId: reciter),
          ),
        ),
      );

  Future<void> pickSudais(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), 'sudais');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Sudais').last);
    await tester.pumpAndSettle();
  }

  testWidgets('the first download explains reciters and can change it',
      (tester) async {
    await storage.setString('download_reciter_explained', 'false');
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.download_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Alafasy'), findsOneWidget);
    expect(find.textContaining('separately for each reciter'), findsOneWidget);
    verifyNever(() => downloads.downloadSurah(any(), any()));

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await pickSudais(tester);
    expect(find.textContaining('Sudais'), findsOneWidget);
    await tester.tap(find.text('Download'));
    await tester.pumpAndSettle();

    verify(() => downloads.downloadSurah(1, sudais)).called(1);
    expect(storage.getReciterId(), sudais);
    expect(storage.getString('download_reciter_explained'), 'true');
  });

  testWidgets('closing the explanation downloads nothing and asks again',
      (tester) async {
    await storage.setString('download_reciter_explained', 'false');
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.download_rounded));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    verifyNever(() => downloads.downloadSurah(any(), any()));
    expect(storage.getString('download_reciter_explained'), 'false');
  });

  testWidgets('later downloads name the reciter, and can be replaced',
      (tester) async {
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.download_rounded));
    await tester.pumpAndSettle();
    verify(() => downloads.downloadSurah(1, alafasy)).called(1);
    expect(find.text('Downloading Al-Faatiha by Alafasy'), findsOneWidget);

    await tester.tap(find.text('Change Reciter'));
    await tester.pumpAndSettle();
    await pickSudais(tester);

    verify(() => downloads.cancelDownload(1, alafasy)).called(1);
    verify(() => downloads.downloadSurah(1, sudais)).called(1);
    expect(storage.getReciterId(), sudais);
  });

  testWidgets('the message goes away by itself', (tester) async {
    await pumpButton(tester);
    await tester.tap(find.byIcon(Icons.download_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Downloads offers to listen to the reciter it lists',
      (tester) async {
    Widget card(String reciter) => app(
          Scaffold(
              body: DownloadReciterCard(reciterId: reciter, onChange: () {})),
        );
    await tester.pumpWidget(card(alafasy));
    expect(find.textContaining("You're listening"), findsNothing);

    await tester.pumpWidget(card(sudais));
    expect(find.text("You're listening to Alafasy"), findsOneWidget);
    await tester.tap(find.textContaining('Switch to'));
    await tester.pumpAndSettle();

    expect(storage.getReciterId(), sudais);
    expect(find.textContaining("You're listening"), findsNothing);
  });

  testWidgets('says when a download fails', (tester) async {
    when(() => downloads.downloadSurah(1, alafasy))
        .thenAnswer((_) async => false);
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.download_rounded));
    await tester.pump();

    expect(find.textContaining("Couldn't download"), findsOneWidget);
  });

  testWidgets('asks before cancelling', (tester) async {
    downloads.downloadProgress.value = {'1_$alafasy': 0.5};
    await pumpButton(tester);

    await tester.tap(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('No'));
    await tester.pump(const Duration(milliseconds: 300));
    verifyNever(() => downloads.cancelDownload(any(), any()));

    await tester.tap(find.byType(IconButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Yes, Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    verify(() => downloads.cancelDownload(1, alafasy)).called(1);
  });

  testWidgets('asks before deleting', (tester) async {
    downloads.completedDownloads.value = {'1_$alafasy'};
    await pumpButton(tester);

    await tester.tap(find.byIcon(Icons.download_done_rounded));
    await tester.pumpAndSettle();
    verifyNever(() => downloads.deleteSurah(any(), any()));

    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    verify(() => downloads.deleteSurah(1, alafasy)).called(1);
  });

  testWidgets('follows the download and the chosen reciter', (tester) async {
    await pumpButton(tester);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);

    downloads.completedDownloads.value = {'1_$alafasy'};
    await tester.pump();
    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);

    await pumpButton(tester, reciter: sudais);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);
  });
}
