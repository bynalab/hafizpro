import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/reciters.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/extension/collection.dart';
import 'package:hafiz_test/locator.dart';
import 'package:hafiz_test/main_menu/download_manager_screen.dart';
import 'package:hafiz_test/model/bookmark.model.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/settings/settings_controller.dart';
import 'package:hafiz_test/settings/sheets/reciter_picker_sheet.dart';
import 'package:hafiz_test/tv/tv_quran_reader.dart';
import 'package:hafiz_test/tv/tv_reading_position.dart';
import 'package:hafiz_test/tv/tv_theme.dart';
import 'package:hafiz_test/tv/widgets/tv_focusable.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Landscape home for Android TV: resume, bookmarks and the full surah grid,
/// all reachable with the D-pad.
class TvHomeScreen extends StatefulWidget {
  const TvHomeScreen({super.key});

  @override
  State<TvHomeScreen> createState() => _TvHomeScreenState();
}

class _TvHomeScreenState extends State<TvHomeScreen> {
  final _storage = getIt<IStorageService>();

  static const int _gridColumns = 5;

  @override
  void initState() {
    super.initState();
    AnalyticsService.trackScreenView('TV Home');
  }

  Future<void> _openReader(Surah surah, {int? ayahNumber}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TvQuranReader(
          surah: surah,
          initialAyahNumber: ayahNumber,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _pickReciter() async {
    final selected = await ReciterPickerSheet(
      selected: _storage.getReciterId(),
    ).openBottomSheet(context);
    if (selected == null) return;
    final controller = SettingsController();
    await controller.setReciter(selected.identifier);
    controller.dispose();
    if (mounted) setState(() {});
  }

  Future<void> _openDownloads() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DownloadManagerScreen()),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resume = TvReadingPosition.load(_storage);
    final bookmarks = _storage.getBookmarks();
    final reciterName = reciters
        .firstWhereOrNull((r) => r.identifier == _storage.getReciterId())
        ?.englishName;

    return Scaffold(
      backgroundColor: TvPalette.background,
      body: Padding(
        padding: tvSafeArea,
        child: FocusTraversalGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Image.asset('assets/img/logo.png', height: 52),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        l10n.appTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: TvPalette.textPrimary,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: TvActionButton(
                        icon: Icons.record_voice_over_rounded,
                        label: reciterName ?? l10n.settingsSelectReciterTitle,
                        onSelect: _pickReciter,
                      ),
                    ),
                    const SizedBox(width: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 260),
                      child: TvActionButton(
                        icon: Icons.download_for_offline_rounded,
                        label: l10n.audioDownloadsTitle,
                        onSelect: _openDownloads,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (resume != null) ...[
                        _SectionTitle(l10n.tvContinueReading),
                        _ResumeCard(
                          surah: findSurahByNumber(resume.surahNumber),
                          ayahNumber: resume.ayahNumber,
                          onSelect: () => _openReader(
                            findSurahByNumber(resume.surahNumber),
                            ayahNumber: resume.ayahNumber,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                      if (bookmarks.isNotEmpty) ...[
                        _SectionTitle(l10n.bookmarksTitle),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          child: Row(
                            children: [
                              for (final b in bookmarks)
                                Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 16,
                                  ),
                                  child: _BookmarkTile(
                                    bookmark: b,
                                    onSelect: () => _openReader(
                                      findSurahByNumber(b.surah.number),
                                      ayahNumber: b.ayah.numberInSurah,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                      _SectionTitle(l10n.surahListTitle),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        clipBehavior: Clip.none,
                        itemCount: surahList.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: _gridColumns,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 1.35,
                        ),
                        itemBuilder: (context, i) {
                          final surah = surahList[i];
                          return _SurahTile(
                            surah: surah,
                            autofocus: resume == null && i == 0,
                            onSelect: () => _openReader(surah),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: TvPalette.textSecondary,
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  final Surah surah;
  final int ayahNumber;
  final VoidCallback onSelect;

  const _ResumeCard({
    required this.surah,
    required this.ayahNumber,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: 460,
        child: TvFocusable(
          autofocus: true,
          onSelect: onSelect,
          focusScale: 1.02,
          builder: (context, focused) => Container(
            padding: const EdgeInsets.all(20),
            color: focused ? TvPalette.brand : TvPalette.card,
            child: Row(
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 40,
                  color: TvPalette.accent,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah.englishName,
                        style: GoogleFonts.cairo(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: TvPalette.textPrimary,
                        ),
                      ),
                      Text(
                        context.l10n.verseNumberLabel(ayahNumber),
                        style: const TextStyle(
                          fontSize: 16,
                          color: TvPalette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_fill_rounded,
                  size: 40,
                  color: TvPalette.textPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BookmarkTile extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback onSelect;

  const _BookmarkTile({required this.bookmark, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: TvFocusable(
        onSelect: onSelect,
        builder: (context, focused) => Container(
          padding: const EdgeInsets.all(16),
          color: focused ? TvPalette.brand : TvPalette.card,
          child: Row(
            children: [
              const Icon(Icons.bookmark_rounded, color: TvPalette.focus),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bookmark.surah.englishName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: TvPalette.textPrimary,
                      ),
                    ),
                    Text(
                      context.l10n
                          .verseNumberLabel(bookmark.ayah.numberInSurah),
                      style: const TextStyle(
                        fontSize: 14,
                        color: TvPalette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  final Surah surah;
  final bool autofocus;
  final VoidCallback onSelect;

  const _SurahTile({
    required this.surah,
    required this.onSelect,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    return TvFocusable(
      autofocus: autofocus,
      onSelect: onSelect,
      semanticLabel: '${surah.number}. ${surah.englishName}',
      builder: (context, focused) => Container(
        padding: const EdgeInsets.all(12),
        color: focused ? TvPalette.brand : TvPalette.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: TvPalette.accent, width: 1.5),
              ),
              child: Text(
                '${surah.number}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: TvPalette.textPrimary,
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  surah.englishName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: TvPalette.textPrimary,
                  ),
                ),
                Text(
                  context.l10n.testVersesCount(surah.numberOfAyahs),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    color: TvPalette.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
