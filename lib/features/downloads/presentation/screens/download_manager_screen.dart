import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/features/downloads/presentation/surah_download_actions.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_reciter_card.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_surah_tile.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/no_surahs_found.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/features/settings/presentation/controllers/reciter_controller.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/reciter_picker_sheet.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

@RoutePage()
class DownloadManagerScreen extends ConsumerStatefulWidget {
  const DownloadManagerScreen({super.key});

  @override
  ConsumerState<DownloadManagerScreen> createState() =>
      _DownloadManagerScreenState();
}

class _DownloadManagerScreenState extends ConsumerState<DownloadManagerScreen> {
  final AudioDownloadService _downloadService = getIt<AudioDownloadService>();

  late String _selectedReciterId;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _selectedReciterId = ref.read(reciterProvider);
    _downloadService.loadDownloads(_selectedReciterId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickReciter() async {
    final selected = await ReciterPickerSheet(
      selected: _selectedReciterId,
    ).openBottomSheet(context);

    if (selected != null && selected.identifier != _selectedReciterId) {
      setState(() {
        _selectedReciterId = selected.identifier;
      });
      _downloadService.loadDownloads(_selectedReciterId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent = theme.colorScheme.primary;
    const goldAccent = Color(0xFFD4AF37);

    final query = _searchQuery.toLowerCase().trim();
    final filteredSurahs = surahList.where((surah) {
      if (query.isEmpty) return true;
      return surah.number.toString() == query ||
          surah.englishName.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF131716) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: _isSearching
            ? Container(
                height: 38,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1C2220)
                      : const Color(0xFFEFF3F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? primaryAccent.withValues(alpha: 0.1)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    textAlignVertical: TextAlignVertical.center,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                    },
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      hintText: context.l10n.searchSurahHint,
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white30 : Colors.black38,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear_rounded,
                                  color:
                                      isDark ? Colors.white60 : Colors.black54,
                                  size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                    ),
                  ),
                ),
              )
            : Text(
                context.l10n.offlineDownloads,
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: isDark ? Colors.white : const Color(0xFF003028),
                ),
              ),
        actions: [
          if (_isSearching)
            IconButton(
              icon: Icon(Icons.close_rounded,
                  color: isDark ? Colors.white60 : Colors.black54),
              onPressed: () {
                setState(() {
                  _isSearching = false;
                  _searchQuery = '';
                  _searchController.clear();
                });
              },
            )
          else
            IconButton(
              icon: Icon(Icons.search_rounded, color: primaryAccent),
              onPressed: () {
                setState(() {
                  _isSearching = true;
                });
              },
            ),
          const SizedBox(width: 12),
        ],
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: () {
                if (_isSearching) {
                  setState(() {
                    _isSearching = false;
                    _searchQuery = '';
                    _searchController.clear();
                  });
                } else {
                  Navigator.of(context).pop();
                }
              },
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1C2220)
                      : const Color(0xFFEFF3F1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 14,
                    color: isDark ? Colors.white : const Color(0xFF111827),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          DownloadReciterCard(
            reciterId: _selectedReciterId,
            onChange: _pickReciter,
          ),

          // Surah List Label with Elegant Geometric Accents
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Row(
              children: [
                Transform.rotate(
                  angle: 0.785398,
                  child: Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: goldAccent)),
                ),
                const SizedBox(width: 10),
                Text(
                  'QURAN AUDIO PLAYLISTS',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                    color: isDark ? Colors.white38 : Colors.black45,
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Main List
          Expanded(
            child: filteredSurahs.isEmpty
                ? const NoSurahsFound()
                : ListenableBuilder(
                    listenable: Listenable.merge([
                      _downloadService.downloadProgress,
                      _downloadService.completedDownloads,
                    ]),
                    builder: (context, _) => ListView.builder(
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: filteredSurahs.length,
                      itemBuilder: (context, index) {
                        final surah = filteredSurahs[index];
                        final actions =
                            SurahDownloadActions(surah, _selectedReciterId);
                        final key = AudioDownloadService.keyFor(
                            surah.number, _selectedReciterId);

                        return DownloadSurahTile(
                          surah: surah,
                          isDownloaded: _downloadService
                              .completedDownloads.value
                              .contains(key),
                          progress:
                              _downloadService.downloadProgress.value[key],
                          onDownload: actions.download,
                          onCancel: () => actions.cancel(context),
                          onDelete: () => actions.delete(context),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
