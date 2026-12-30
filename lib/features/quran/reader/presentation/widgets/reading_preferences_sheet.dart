import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/translation_picker_sheet.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/shared/widgets/app_switch.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';
import 'package:hafiz_test/util/reading_preferences.dart';

/// How verses look in the readers. Opened from a reader and from Settings.
class ReadingPreferencesSheet extends ConsumerStatefulWidget {
  const ReadingPreferencesSheet({super.key, this.onChanged});

  /// Called after each change, while the sheet is still open.
  final VoidCallback? onChanged;

  Future<void> openBottomSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => this,
    );
  }

  @override
  ConsumerState<ReadingPreferencesSheet> createState() =>
      _ReadingPreferencesSheetState();
}

class _ReadingPreferencesSheetState
    extends ConsumerState<ReadingPreferencesSheet> {
  static const _fonts = [
    ('Amiri', 'Amiri', GoogleFonts.amiri),
    ('Lateef', 'Lateef', GoogleFonts.lateef),
    ('Scheher.', 'Scheherazade New', GoogleFonts.scheherazadeNew),
  ];

  final _storage = getIt<IStorageService>();
  late ReadingPreferences _prefs = ReadingPreferences.fromStorage(_storage);

  Future<void> _saveAndClose(Future<void> saving) async {
    await saving;
    if (!mounted) return;
    widget.onChanged?.call();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final panelBg = isDark ? const Color(0xFF121212) : Colors.white;
    final onPanel = isDark ? Colors.white : const Color(0xFF111827);
    final muted = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final layouts = [
      (
        QuranReaderViewMode.normal,
        context.l10n.quranSettingsLayoutList,
        Icons.view_list_rounded,
      ),
      (
        QuranReaderViewMode.verseFocus,
        context.l10n.quranSettingsLayoutFocus,
        Icons.auto_stories_rounded,
      ),
      (
        QuranReaderViewMode.mushaf,
        context.l10n.quranSettingsLayoutMushaf,
        Icons.menu_book_rounded,
      ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.64,
        minChildSize: 0.44,
        maxChildSize: 0.88,
        builder: (context, scrollController) {
          return Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            decoration: BoxDecoration(
              color: panelBg,
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: isDark ? 0.04 : 0.06,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Image.asset(
                            'assets/img/faded_vector_quran.png',
                            width: 88,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: muted.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      context.l10n.readingPreferencesTitle,
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: onPanel,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _DenseSwitchTile(
                      title: context.l10n.translationLabel,
                      subtitle: context.l10n.translationSubtitle,
                      icon: Icons.translate_rounded,
                      value: _prefs.showTranslation,
                      isDark: isDark,
                      onChanged: (v) async {
                        await setShowTranslationPreference(
                          _storage,
                          v,
                        );
                        setState(
                            () => _prefs = _prefs.copyWith(showTranslation: v));
                        widget.onChanged?.call();
                      },
                    ),
                    const SizedBox(height: 6),
                    _ActionTile(
                      title: context.l10n.changeTranslationTitle,
                      subtitle: context.l10n.changeTranslationSubtitle,
                      icon: Icons.language_rounded,
                      isDark: isDark,
                      onTap: () async {
                        final settings = ref.read(settingsRepositoryProvider);
                        final result = await TranslationPickerSheet(
                                selected: settings.translationId)
                            .openBottomSheet(context);
                        if (result != null) {
                          await settings.setTranslationId(result.id);
                          widget.onChanged?.call();
                        }
                      },
                    ),
                    const SizedBox(height: 6),
                    _DenseSwitchTile(
                      title: context.l10n.transliterationLabel,
                      subtitle: context.l10n.transliterationSubtitle,
                      icon: Icons.text_fields_rounded,
                      value: _prefs.showTransliteration,
                      isDark: isDark,
                      onChanged: (v) async {
                        await setShowTransliterationPreference(
                          _storage,
                          v,
                        );
                        setState(() =>
                            _prefs = _prefs.copyWith(showTransliteration: v));
                        widget.onChanged?.call();
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.format_size_rounded,
                            size: 18, color: onPanel),
                        const SizedBox(width: 6),
                        Text(
                          context.l10n.quranSettingsFontSize,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: onPanel,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_prefs.arabicFontSize.toInt()}px',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: AppColors.green500,
                        inactiveTrackColor: isDark
                            ? const Color(0xFF374151)
                            : const Color(0xFFD1D5DB),
                        thumbColor: AppColors.green500,
                        overlayColor: AppColors.green500.withValues(alpha: 0.1),
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                      ),
                      child: Slider(
                        value: _prefs.arabicFontSize,
                        min: 18,
                        max: 48,
                        divisions: 15,
                        onChanged: (v) async {
                          await setArabicFontSizePreference(
                            _storage,
                            v,
                          );
                          setState(() =>
                              _prefs = _prefs.copyWith(arabicFontSize: v));
                          widget.onChanged?.call();
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.quranSettingsArabicFont,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: onPanel,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      spacing: 6,
                      children: [
                        for (final (name, family, style) in _fonts)
                          Expanded(
                            child: _FontOption(
                              name: name,
                              isSelected:
                                  _prefs.arabicFontFamily.toLowerCase() ==
                                      family.toLowerCase(),
                              isDark: isDark,
                              onTap: () => _saveAndClose(
                                setArabicFontFamilyPreference(
                                  _storage,
                                  family,
                                ),
                              ),
                              fontStyle: style(),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      context.l10n.quranSettingsLayout,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: onPanel,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      spacing: 6,
                      children: [
                        for (final (mode, label, icon) in layouts)
                          Expanded(
                            child: _LayoutChip(
                              label: label,
                              icon: icon,
                              selected: _prefs.readerViewMode == mode,
                              isDark: isDark,
                              onTap: () => _saveAndClose(
                                setQuranReaderViewModePreference(
                                  _storage,
                                  mode,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DenseSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool value;
  final bool isDark;
  final Future<void> Function(bool next) onChanged;

  const _DenseSwitchTile({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final onPanel = isDark ? Colors.white : const Color(0xFF111827);
    final muted = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final rowBg = isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF8FAFC);
    final sub = subtitle;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
      decoration: BoxDecoration(
        color: rowBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: onPanel),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: onPanel,
                  ),
                ),
                if (sub != null && sub.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                      color: muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Transform.scale(
            scale: 0.88,
            alignment: Alignment.center,
            child: AppSwitch(
              value: value,
              onChanged: (v) => onChanged(v),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _ActionTile({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final onPanel = isDark ? Colors.white : const Color(0xFF111827);
    final muted = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final rowBg = isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF8FAFC);
    final sub = subtitle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
          decoration: BoxDecoration(
            color: rowBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: onPanel),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: onPanel,
                      ),
                    ),
                    if (sub != null && sub.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        sub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayoutChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _LayoutChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.green500;
    final onPanel = isDark ? Colors.white : const Color(0xFF111827);
    final bg = selected
        ? activeColor.withValues(alpha: 0.12)
        : (isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF8FAFC));
    final border = selected
        ? activeColor
        : (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE5E7EB));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? activeColor : onPanel.withValues(alpha: 0.75),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? activeColor : onPanel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FontOption extends StatelessWidget {
  final String name;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;
  final TextStyle fontStyle;

  const _FontOption({
    required this.name,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
    required this.fontStyle,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppColors.green500;
    final bgColor = isSelected
        ? activeColor.withValues(alpha: 0.1)
        : (isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF8FAFC));
    final borderColor = isSelected
        ? activeColor
        : (isDark
            ? Colors.white.withValues(alpha: 0.08)
            : const Color(0xFFE5E7EB));
    final textColor = isDark ? Colors.white : const Color(0xFF111827);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'بسم',
              style: fontStyle.copyWith(
                fontSize: 15,
                color: textColor,
                height: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? activeColor
                    : textColor.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
