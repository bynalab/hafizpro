import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/data/reciters.dart';
import 'package:hafiz_test/data/surah_list.dart';
import 'package:hafiz_test/extension/collection.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/download_surah_tile.dart';
import 'package:hafiz_test/features/downloads/presentation/widgets/no_surahs_found.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/model/surah.model.dart';
import 'package:hafiz_test/services/audio_download_service.dart';
import 'package:hafiz_test/services/network.services.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/surah_source.dart';
import 'package:hafiz_test/services/tarteel_audio_resolver.dart';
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
  final NetworkServices _networkServices = getIt<NetworkServices>();
  final SurahSource _surahSource = getIt<SurahSource>();

  late String _selectedReciterId;
  TarteelSelection? _currentSelection;
  bool _isLoadingSelection = false;
  final Set<int> _deletingSurahs = {};

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSearching = false;

  final Map<int, bool> _downloadedStatus = {};

  @override
  void initState() {
    super.initState();
    _selectedReciterId = ref.read(settingsRepositoryProvider).reciterId;
    _resolveReciterSelection();
    _downloadService.downloadProgress.addListener(_onProgressChanged);
  }

  @override
  void dispose() {
    _downloadService.downloadProgress.removeListener(_onProgressChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onProgressChanged() {
    _refreshDownloadStatus();
  }

  Future<void> _refreshDownloadStatus() async {
    if (_currentSelection == null) return;

    final tempMap = <int, bool>{};
    final futures = surahList.map((surah) async {
      final isDownloaded = await _downloadService.isSurahDownloaded(
        surah.number,
        _selectedReciterId,
        _currentSelection!,
        surah,
      );
      tempMap[surah.number] = isDownloaded;
    });

    await Future.wait(futures);

    if (mounted) {
      setState(() {
        _downloadedStatus.clear();
        _downloadedStatus.addAll(tempMap);
      });
    }
  }

  Future<void> _resolveReciterSelection() async {
    setState(() => _isLoadingSelection = true);
    _currentSelection = await TarteelAudioResolver.resolve(
      networkServices: _networkServices,
      reciterId: _selectedReciterId,
      surahNumber: 1, // Just use Fatiha to resolve the base format
      checkNetwork: false,
    );
    if (mounted) {
      setState(() => _isLoadingSelection = false);
      _refreshDownloadStatus();
    }
  }

  Future<void> _pickReciter() async {
    final selected = await ReciterPickerSheet(
      selected: _selectedReciterId,
    ).openBottomSheet(context);

    if (selected != null && selected.identifier != _selectedReciterId) {
      setState(() {
        _selectedReciterId = selected.identifier;
      });
      _resolveReciterSelection();
    }
  }

  Future<void> _downloadSurah(Surah baseSurah) async {
    if (_currentSelection == null) return;

    final fullSurah = await _surahSource.getSurah(baseSurah.number);

    await _downloadService.downloadSurah(
      surahNumber: fullSurah.number,
      reciterId: _selectedReciterId,
      selection: _currentSelection!,
      surah: fullSurah,
    );
    _refreshDownloadStatus();
  }

  Future<void> _deleteSurah(Surah baseSurah) async {
    if (_currentSelection == null) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor:
            isDark ? const Color(0xFF161C1A) : const Color(0xFFF4F7F6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          context.l10n.deleteDownload,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF003028),
          ),
        ),
        content: Text(
          context.l10n.deleteDownloadConfirm(baseSurah.englishName),
          style: TextStyle(
            color: isDark ? Colors.white70 : const Color(0xFF556660),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              context.l10n.commonCancel,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white38 : Colors.grey[600],
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              context.l10n.commonYes,
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _deletingSurahs.add(baseSurah.number);
    });

    try {
      final fullSurah = await _surahSource.getSurah(baseSurah.number);
      await _downloadService.deleteSurah(
          baseSurah.number, _selectedReciterId, _currentSelection!, fullSurah);
      _refreshDownloadStatus();
    } finally {
      if (mounted) {
        setState(() {
          _deletingSurahs.remove(baseSurah.number);
        });
      }
    }
  }

  Future<void> _cancelDownload(Surah surah) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor:
            isDark ? const Color(0xFF161C1A) : const Color(0xFFF4F7F6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(context.l10n.cancelDownloadTitle,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(context.l10n.cancelDownloadConfirm(surah.englishName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.dialogNo,
                style: TextStyle(
                    color: isDark ? Colors.white38 : Colors.grey[600],
                    fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.dialogYesCancel,
                style: const TextStyle(
                    color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    if (_currentSelection == null) return;
    final fullSurah = await _surahSource.getSurah(surah.number);
    await _downloadService.cancelDownload(
      surah.number,
      _selectedReciterId,
      _currentSelection!,
      fullSurah,
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryAccent = theme.colorScheme.primary;
    const goldAccent = Color(0xFFD4AF37);

    final reciterName = reciters
            .firstWhereOrNull((r) => r.identifier == _selectedReciterId)
            ?.englishName ??
        'Select Reciter';

    final query = _searchQuery.toLowerCase().trim();
    final filteredSurahs = surahList.where((surah) {
      if (query.isEmpty) return true;
      return surah.number.toString() == query ||
          surah.englishName.toLowerCase().contains(query);
    }).toList();

    // Premium Islamic themed canvas
    final canvasBgColor =
        isDark ? const Color(0xFF0E1211) : const Color(0xFFF7FAF9);

    return Scaffold(
      backgroundColor: canvasBgColor,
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
          // Breathtaking Islamic-styled Reciter Picker Header Panel
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF131716) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? primaryAccent.withValues(alpha: 0.15)
                    : Colors.black.withValues(alpha: 0.04),
                width: 1.5,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: _pickReciter,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    // Royal 8-pointed star ornament (۞) for selector
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.rotate(
                          angle: 0.785398,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: primaryAccent.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: goldAccent.withValues(alpha: 0.4),
                                  width: 1.2),
                            ),
                          ),
                        ),
                        Icon(Icons.mic_external_on_rounded,
                            size: 20, color: primaryAccent),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Reciter Profile',
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white38 : Colors.black38,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reciterName,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.unfold_more_rounded,
                      color: isDark ? Colors.white38 : Colors.black38,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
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
            child: _isLoadingSelection
                ? const Center(child: CircularProgressIndicator())
                : filteredSurahs.isEmpty
                    ? const NoSurahsFound()
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: filteredSurahs.length,
                        itemBuilder: (context, index) {
                          final surah = filteredSurahs[index];

                          return ValueListenableBuilder<Map<String, double>>(
                            valueListenable: _downloadService.downloadProgress,
                            builder: (context, progressMap, _) =>
                                DownloadSurahTile(
                              surah: surah,
                              isDownloaded:
                                  _downloadedStatus[surah.number] ?? false,
                              isDeleting:
                                  _deletingSurahs.contains(surah.number),
                              progress: progressMap[
                                  '${surah.number}_$_selectedReciterId'],
                              onDownload: () => _downloadSurah(surah),
                              onCancel: () => _cancelDownload(surah),
                              onDelete: () => _deleteSurah(surah),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
