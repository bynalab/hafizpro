import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/quran/reader/presentation/widgets/ayah_card.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_state.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

import '../../test_helper.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const surah2 = AudioState(currentSurahNumber: 2);
  const juz1 = AudioState(currentJuzNumber: 1);

  for (final (name, audio, juzNumber, currentVerse, icon) in [
    ('playing', surah2.copyWith(isPlaying: true), null, 0, Icons.pause),
    ('paused', surah2, null, 0, Icons.play_arrow_rounded),
    (
      'at another verse',
      surah2.copyWith(isPlaying: true),
      null,
      1,
      Icons.play_arrow_rounded,
    ),
    (
      'in a juz while its surah plays',
      surah2.copyWith(isPlaying: true),
      1,
      0,
      Icons.play_arrow_rounded,
    ),
    ('in a juz that plays', juz1.copyWith(isPlaying: true), 1, 0, Icons.pause),
    ('loading', surah2.copyWith(isLoading: true), null, 0, null),
  ]) {
    testWidgets('verse button: $name', (tester) async {
      final current = ValueNotifier<int?>(currentVerse);
      addTearDown(current.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioCenterProvider
                .overrideWith(() => FakeAudioCenter(initial: audio)),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AyahCard(
                surah: findSurahByNumber(2),
                ayah: Ayah(numberInSurah: 1, text: 'الم'),
                index: 0,
                juzNumber: juzNumber,
                playingIndexNotifier: current,
                prefs: const ReadingPreferences(
                  showTranslation: false,
                  showTransliteration: false,
                  arabicFontSize: 24,
                  arabicFontFamily: 'Amiri',
                  trackingMode: 'off',
                ),
              ),
            ),
          ),
        ),
      );

      expect(
        icon == null
            ? find.byType(CircularProgressIndicator)
            : find.byIcon(icon),
        findsOneWidget,
      );
    });
  }
}
