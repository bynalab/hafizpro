import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_reminders.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/leading_circle.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/settings_group.dart';
import 'package:hafiz_test/features/settings/presentation/widgets/settings_tile.dart';
import 'package:hafiz_test/services/analytics_service.dart';
import 'package:hafiz_test/services/tts_service.dart';
import 'package:hafiz_test/shared/widgets/app_switch.dart';
import 'package:hafiz_test/util/l10n_extensions.dart';

/// The voice and the reminders. Every change is saved at once.
class AdhkarSettingsSheet extends ConsumerStatefulWidget {
  const AdhkarSettingsSheet({super.key});

  Future<void> openBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0E0E0E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => this,
    );
  }

  @override
  ConsumerState<AdhkarSettingsSheet> createState() =>
      _AdhkarSettingsSheetState();
}

class _AdhkarSettingsSheetState extends ConsumerState<AdhkarSettingsSheet> {
  late final AdhkarReminders _reminders;
  bool _notificationsBlocked = false;

  @override
  void initState() {
    super.initState();
    _reminders = ref.read(adhkarRemindersProvider);
  }

  Future<void> _turnOn(AdhkarReminder reminder, TimeOfDay time) async {
    final wasOn = _reminders.isOn(reminder);
    final allowed = await _reminders.turnOn(reminder, time);
    if (allowed) _track(reminder, wasOn, true);
    if (mounted) setState(() => _notificationsBlocked = !allowed);
  }

  Future<void> _turnOff(AdhkarReminder reminder) async {
    await _reminders.turnOff(reminder);
    _track(reminder, true, false);
    if (mounted) setState(() {});
  }

  void _track(AdhkarReminder reminder, bool wasOn, bool isOn) {
    if (wasOn == isOn) return;
    AnalyticsService.trackSettingsChanged(
      'adhkar_reminder_${reminder.name}',
      wasOn,
      isOn,
    );
  }

  /// Choosing a time also turns the reminder on.
  Future<void> _pickTime(AdhkarReminder reminder) async {
    final time = await showTimePicker(
      context: context,
      initialTime: _reminders.timeOf(reminder),
    );
    if (time != null) await _turnOn(reminder, time);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2A2A2A)
                      : const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Center(
              child: Text(
                context.l10n.adhkarSettingsTitle,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF111827),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SettingsGroup(
              title: context.l10n.adhkarSettingsVoiceGroup,
              children: [
                SettingsTile(
                  leading: const LeadingCircle(Icons.record_voice_over_rounded),
                  title: context.l10n.adhkarSettingsVoiceTitle,
                  subtitle: context.l10n.adhkarSettingsVoiceSubtitle,
                  onTap: () {
                    Navigator.pop(context);
                    getIt<TtsService>().openSystemTtsSettings();
                  },
                ),
              ],
            ),
            // Browsers can't schedule notifications.
            if (!kIsWeb)
              SettingsGroup(
                title: context.l10n.adhkarRemindersTitle,
                children: [
                  for (final (reminder, title, icon) in [
                    (
                      AdhkarReminder.morning,
                      context.l10n.adhkarReminderMorning,
                      Icons.wb_sunny_outlined,
                    ),
                    (
                      AdhkarReminder.evening,
                      context.l10n.adhkarReminderEvening,
                      Icons.nights_stay_outlined,
                    ),
                  ])
                    SettingsTile(
                      leading: LeadingCircle(icon),
                      title: title,
                      subtitle: _reminders.timeOf(reminder).format(context),
                      trailing: AppSwitch(
                        value: _reminders.isOn(reminder),
                        onChanged: (on) => on
                            ? _turnOn(reminder, _reminders.timeOf(reminder))
                            : _turnOff(reminder),
                      ),
                      onTap: () => _pickTime(reminder),
                    ),
                ],
              ),
            if (_notificationsBlocked)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  context.l10n.adhkarRemindersBlocked,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
