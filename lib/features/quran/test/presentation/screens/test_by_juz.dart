import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/data/juz_list.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/reciter_picker_sheet.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_screen.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/test_random_ayah.dart';
import 'package:hafiz_test/shared/widgets/compatibility_error_view.dart';

@RoutePage(name: 'TestByJuzRoute')
class TestByJuz extends ConsumerStatefulWidget {
  final int juzNumber;

  const TestByJuz({super.key, @PathParam() required this.juzNumber});

  @override
  ConsumerState<TestByJuz> createState() => _TestPage();
}

class _TestPage extends ConsumerState<TestByJuz> {
  late final AudioCenter _audioCenter;
  late final QuranRepository _quran;

  late final SettingsRepository _settings;

  bool isLoading = true;
  bool hasError = false;
  String? errorMessage;

  late Ayah currentAyah;

  Surah surah = Surah();

  bool get _isReciterModeError {
    return (errorMessage ?? '').toLowerCase().contains('surah-by-surah');
  }

  Future<void> _changeReciterAndRetry() async {
    final selected = await ReciterPickerSheet(
      selected: _settings.reciterId,
      showOnlyVerseByVerse: _isReciterModeError,
    ).openBottomSheet(context);
    if (selected == null) return;

    await ref
        .read(reciterProvider.notifier)
        .choose(selected.identifier, updatePlayer: false);
    await init();
  }

  Future<void> init() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      hasError = false;
      errorMessage = null;
    });

    try {
      final (surahNumber, ayahNumber) =
          TestRandomAyah.pickFromJuz(findJuzByNumber(widget.juzNumber));
      surah = await _quran.getSurah(surahNumber);

      if (surah.isSurahLevelAudio) {
        throw StateError(
          'Selected reciter audio is surah-by-surah, which cannot be used for Test. Please choose a verse-by-verse reciter.',
        );
      }

      currentAyah = surah.getAyah(ayahNumber);

      await getIt<AudioServices>().setAudioSource(currentAyah.audioSource);

      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading juz for test: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
          hasError = true;
          errorMessage = e.toString();
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _audioCenter = ref.read(audioCenterProvider);
    _quran = ref.read(quranRepositoryProvider);
    _settings = ref.read(settingsRepositoryProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _audioCenter.beginTestSession();
      init();
    });
  }

  @override
  void dispose() {
    _audioCenter.endTestSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          // Track back press
          AnalyticsService.trackBackPress(fromScreen: 'Test By Juz');
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surface
            : Colors.white,
        appBar: AppBar(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.surface
              : Colors.white,
          surfaceTintColor: Theme.of(context).brightness == Brightness.dark
              ? Theme.of(context).colorScheme.primary
              : const Color(0xFF004B40),
          scrolledUnderElevation: 0,
          centerTitle: false,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHigh
                          .withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: SvgPicture.asset(
                      'assets/img/arrow_back.svg',
                      width: 18,
                      height: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '${context.l10n.juzNumberLabel(widget.juzNumber)} • ${surah.englishName} (${surah.number.toString().padLeft(2, '0')})',
                style: GoogleFonts.montserrat(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Theme.of(context).colorScheme.onSurface
                      : const Color(0xFF222222),
                ),
              ),
            ],
          ),
        ),
        body: Stack(
          children: [
            if (hasError)
              _isReciterModeError
                  ? CompatibilityErrorView(
                      onChooseReciter: _changeReciterAndRetry,
                      onRetry: init,
                    )
                  : CustomErrorWidget(
                      title: context.l10n.juzTestErrorTitle,
                      message: errorMessage ?? context.l10n.juzTestErrorMessage,
                      icon: Icons.quiz_outlined,
                      color: Colors.purple.shade700,
                      onRetry: () async {
                        await init();
                      },
                      secondaryActionLabel: _isReciterModeError
                          ? context.l10n.changeReciter
                          : null,
                      onSecondaryAction:
                          _isReciterModeError ? _changeReciterAndRetry : null,
                    )
            else
              TestScreen(
                surah: surah,
                currentAyah: isLoading ? Ayah() : currentAyah,
                isLoading: isLoading,
                readFullLabel: context.l10n.testReadEntireJuz,
                onReadFull: ({ayahNumber}) async {
                  final juz = findJuzByNumber(widget.juzNumber);
                  await context.pushJuzReader(
                    juz,
                    initialSurahNumber: surah.number,
                    initialAyahNumber: ayahNumber,
                  );
                },
                onRefresh: init,
              ),
          ],
        ),
      ),
    );
  }
}
