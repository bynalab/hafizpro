import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/constants/app_colors.dart';
import 'package:hafiz_test/core/constants/dashboard_palette.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_reminders.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// Asks once whether to turn on both adhkar reminders.
class AdhkarRemindersOffer extends ConsumerStatefulWidget {
  const AdhkarRemindersOffer({super.key, required this.onAnswered});

  final VoidCallback onAnswered;

  @override
  ConsumerState<AdhkarRemindersOffer> createState() =>
      _AdhkarRemindersOfferState();
}

class _AdhkarRemindersOfferState extends ConsumerState<AdhkarRemindersOffer> {
  late final AdhkarReminders _reminders;
  bool _notificationsBlocked = false;

  @override
  void initState() {
    super.initState();
    _reminders = ref.read(adhkarRemindersProvider);
  }

  Future<void> _turnOn() async {
    final allowed = await _reminders.turnOnAll();
    if (allowed) {
      AnalyticsService.trackSettingsChanged('adhkar_reminders', false, true);
    }
    if (!mounted) return;
    if (allowed) {
      widget.onAnswered();
    } else {
      setState(() => _notificationsBlocked = true);
    }
  }

  Future<void> _decline() async {
    await _reminders.declineOffer();
    if (mounted) widget.onAnswered();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textColor = DashboardPalette.primaryText(context);
    final mutedColor = DashboardPalette.secondaryText(context);

    return Material(
      color: DashboardPalette.cardPeach(context),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.adhkarRemindersOfferTitle,
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _notificationsBlocked
                  ? l10n.adhkarRemindersBlocked
                  : l10n.adhkarRemindersOfferTimes(
                      _reminders.timeOf(AdhkarReminder.morning).format(context),
                      _reminders.timeOf(AdhkarReminder.evening).format(context),
                    ),
              style: GoogleFonts.inter(fontSize: 13, color: mutedColor),
            ),
            const SizedBox(height: 8),
            OverflowBar(
              spacing: 8,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green500,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _turnOn,
                  child: Text(l10n.turnOn),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: textColor),
                  onPressed: _decline,
                  child: Text(l10n.notNow),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
