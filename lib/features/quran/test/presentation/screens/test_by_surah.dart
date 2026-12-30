import 'dart:math';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/providers/audio_providers.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/extension/quran_extension.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/quran/data/quran_repository.dart';
import 'package:hafiz_test/model/ayah.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_center.dart';
import 'package:hafiz_test/services/audio_services.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/reciter_picker_sheet.dart';
import 'package:hafiz_test/features/quran/test/presentation/screens/test_screen.dart';
import 'package:hafiz_test/routes/reader_navigation.dart';
import 'package:hafiz_test/shared/widgets/error.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/surah_picker.dart';
import 'package:hafiz_test/util/test_random_ayah.dart';
import 'package:hafiz_test/util/util.dart';
import 'package:hafiz_test/shared/widgets/compatibility_error_view.dart';

@RoutePage(name: 'TestBySurahRoute')
class TestBySurah extends ConsumerStatefulWidget {
  final int? surahNumber;
  final int? ayahNumber;
  final List<int>? surahNumbers;

  const TestBySurah({
    super.key,
    this.surahNumber,
    this.ayahNumber,
    this.surahNumbers,
  });

  @override
  ConsumerState<TestBySurah> createState() => _TestPage();
}

class _TestPage extends ConsumerState<TestBySurah> {
  late final AudioCenter _audioCenter;
  late final QuranRepository _quran;

  late final SettingsRepository _settings;

  bool isLoading = true;
  bool hasError = false;
  String? errorMessage;

  int? _currentSurahNumber;
  int? _currentAyahNumber;

  List<int> get _sortedSurahNumbers => widget.surahNumbers ?? [];

  int get _currentIndex {
    final sortedList = _sortedSurahNumbers;
    if (sortedList.isEmpty || _currentSurahNumber == null) return -1;
    return sortedList.indexOf(_currentSurahNumber!);
  }

  late Surah surah = Surah();
  late Ayah currentAyah;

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
      final sortedList = _sortedSurahNumbers;
      if (_currentSurahNumber != null) {
        // Use the surah number from state (for navigation)
      } else if (sortedList.isNotEmpty) {
        // First load of custom selection: Pick a random surah from the list
        final random = Random();
        _currentSurahNumber = sortedList[random.nextInt(sortedList.length)];
      } else if (widget.surahNumber == null) {
        _currentSurahNumber = getIt<SurahPicker>().getNextSurah();
      } else {
        _currentSurahNumber = widget.surahNumber!;
      }

      int surahNumberToLoad = _currentSurahNumber!;
      surah = await _quran.getSurah(surahNumberToLoad);

      if (surah.isSurahLevelAudio) {
        throw StateError(
          'Selected reciter audio is surah-by-surah, which cannot be used for Test. Please choose a verse-by-verse reciter.',
        );
      }

      currentAyah = _getAyahForSurah();

      await getIt<AudioServices>().setAudioSource(currentAyah.audioSource);

      if (!mounted) return;

      setState(() {
        isLoading = false;
        hasError = false;
        // Reset navigation ayah number after consumption
        _currentAyahNumber = null;
      });
    } catch (e) {
      debugPrint('Error loading surah for test: $e');

      if (!mounted) return;
      setState(() {
        isLoading = false;
        hasError = true;
        errorMessage = e.toString();
      });
    }
  }

  void _onNextSurah() {
    final currentIndex = _currentIndex;
    if (currentIndex == -1) return;

    final sortedList = _sortedSurahNumbers;
    if (currentIndex < sortedList.length - 1) {
      setState(() {
        _currentSurahNumber = sortedList[currentIndex + 1];
        _currentAyahNumber = 1;
      });

      init();
    } else {
      showSnackBar(context, context.l10n.testEndOfSurah);
    }
  }

  void _onPreviousSurah() {
    final currentIndex = _currentIndex;
    if (currentIndex == -1) return;

    if (currentIndex > 0) {
      final sortedList = _sortedSurahNumbers;
      final prevSurahNumber = sortedList[currentIndex - 1];
      // We need the last ayah number of the previous surah
      final prevSurahData = findSurahByNumber(prevSurahNumber);

      setState(() {
        _currentSurahNumber = prevSurahNumber;
        _currentAyahNumber = prevSurahData.numberOfAyahs;
      });

      init();
    } else {
      showSnackBar(context, context.l10n.testBeginningOfSurah);
    }
  }

  Future<void> _onRefresh() async {
    // For refresh, we want a new random surah (if multi-mode) or same surah random ayah
    if (widget.surahNumbers != null && widget.surahNumbers!.isNotEmpty) {
      _currentSurahNumber = null; // Forces picking a new random one in init()
    }

    await init();
  }

  Ayah _getAyahForSurah() {
    if (_currentAyahNumber != null) {
      return surah.getAyah(_currentAyahNumber);
    }
    return widget.ayahNumber != null
        ? surah.getAyah(widget.ayahNumber)
        : TestRandomAyah.pick(surah.ayahs, surahNumber: surah.number);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          // Track back press
          AnalyticsService.trackBackPress(fromScreen: 'Test By Surah');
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
                '${surah.englishName} (${surah.number.toString().padLeft(2, '0')})',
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
                      title: context.l10n.testErrorTitle,
                      message: errorMessage ?? context.l10n.testErrorMessage,
                      icon: Icons.quiz_outlined,
                      color: Colors.orange.shade700,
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
                onReadFull: ({ayahNumber}) async {
                  final surahNumber = _currentSurahNumber ?? 0;
                  if (surahNumber <= 0) return;

                  await context.pushSurahReader(
                    findSurahByNumber(surahNumber),
                    initialAyahNumber: ayahNumber,
                  );
                },
                onRefresh: _onRefresh,
                onNextBoundary:
                    _sortedSurahNumbers.isNotEmpty ? _onNextSurah : null,
                onPreviousBoundary:
                    _sortedSurahNumbers.isNotEmpty ? _onPreviousSurah : null,
              ),
          ],
        ),
      ),
    );
  }
}
