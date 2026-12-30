import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_reminders.dart';
import 'package:hafiz_test/features/adhkar/presentation/widgets/adhkar_reminders_offer.dart';
import 'package:hafiz_test/features/adhkar/presentation/widgets/adhkar_settings_sheet.dart';
import 'package:hafiz_test/shared/widgets/circle_icon_button.dart';
import 'package:hafiz_test/routes/app_router.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

class AdhkarHomePage extends ConsumerStatefulWidget {
  /// Room for what floats over the bottom of the page.
  final double bottomSpace;

  const AdhkarHomePage({
    super.key,
    required this.bottomSpace,
  });

  @override
  ConsumerState<AdhkarHomePage> createState() => _AdhkarHomePageState();
}

class _AdhkarHomePageState extends ConsumerState<AdhkarHomePage> {
  late final AdhkarReminders _reminders;

  @override
  void initState() {
    super.initState();
    _reminders = ref.read(adhkarRemindersProvider);
  }

  Future<void> _openSettings() async {
    await const AdhkarSettingsSheet().openBottomSheet(context);
    // A reminder may have been turned on, which answers the offer.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF111827);
    final subtitleColor =
        isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: Colors.transparent, // Handled by parent
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.adhkarHomeTitle,
                      style: GoogleFonts.outfit(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleIconButton(
                    icon: Icons.settings,
                    tooltip: context.l10n.settings,
                    onTap: _openSettings,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.adhkarHomeSubtitle,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  height: 1.5,
                  color: subtitleColor,
                ),
              ),
              if (_reminders.shouldOffer) ...[
                const SizedBox(height: 16),
                AdhkarRemindersOffer(onAnswered: () => setState(() {})),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 32),

              // Grid
              Expanded(
                child: GridView.count(
                  padding: EdgeInsets.only(bottom: widget.bottomSpace),
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.85, // Adjust based on image
                  children: [
                    _AdhkarCard(
                      title: context.l10n.adhkarCategoryMorning,
                      imagePath: 'assets/img/morning_adhkar.webp',
                      isDark: isDark,
                      onTap: () => _openList(
                        context,
                        AdhkarService.idMorningEvening,
                      ),
                    ),
                    _AdhkarCard(
                      title: context.l10n.adhkarCategoryEvening,
                      imagePath: 'assets/img/evening_adhkar.webp',
                      isDark: isDark,
                      onTap: () => _openList(
                        context,
                        AdhkarService.idMorningEvening,
                      ),
                    ),
                    _AdhkarCard(
                      title: context.l10n.adhkarCategoryBeforeSleeping,
                      imagePath: 'assets/img/sleep_adhkar.webp',
                      isDark: isDark,
                      onTap: () => _openList(
                        context,
                        AdhkarService.idBeforeSleeping,
                      ),
                    ),
                    _AdhkarCard(
                      title: context.l10n.adhkarCategoryWakingUp,
                      imagePath: 'assets/img/wake_adhkar.webp',
                      isDark: isDark,
                      onTap: () => _openList(
                        context,
                        AdhkarService.idWakingUp,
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

  void _openList(BuildContext context, String adhkarId) {
    context.pushRoute(AdhkarListRoute(adhkarId: adhkarId));
  }
}

class _AdhkarCard extends StatelessWidget {
  final String title;
  final String imagePath;
  final bool isDark;
  final VoidCallback onTap;

  const _AdhkarCard({
    required this.title,
    required this.imagePath,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          image: DecorationImage(
            image: ResizeImage(
              AssetImage(imagePath),
              width: 600, // Optimize memory usage for 4K images
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.1),
                Colors.black.withValues(alpha: 0.7),
              ],
              stops: const [0.5, 0.7, 1.0],
            ),
          ),
          padding: const EdgeInsets.all(16),
          alignment: Alignment.bottomLeft,
          child: Text(
            title,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
