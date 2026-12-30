import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hafiz_test/core/di/locator.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/l10n/app_localizations.dart';
import 'package:hafiz_test/services/notification_service.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hafiz_test/util/stored_time.dart';

final adhkarRemindersProvider = Provider<AdhkarReminders>(
  (ref) => AdhkarReminders(
    getIt<IStorageService>(),
    getIt<NotificationService>(),
  ),
);

enum AdhkarReminder {
  morning(notificationId: 1002, defaultTime: TimeOfDay(hour: 6, minute: 0)),
  evening(notificationId: 1003, defaultTime: TimeOfDay(hour: 17, minute: 0));

  const AdhkarReminder({
    required this.notificationId,
    required this.defaultTime,
  });

  final int notificationId;
  final TimeOfDay defaultTime;
}

/// The daily reminders to read the morning and evening adhkar. Off until
/// turned on.
class AdhkarReminders {
  const AdhkarReminders(this._storage, this._notifications);

  final IStorageService _storage;
  final NotificationService _notifications;

  static const _offerAnsweredKey = 'adhkar_reminders_offer_answered';

  static String _enabledKey(AdhkarReminder reminder) =>
      'adhkar_reminder_${reminder.name}_enabled';

  static String _timeKey(AdhkarReminder reminder) =>
      'adhkar_reminder_${reminder.name}_time';

  bool isOn(AdhkarReminder reminder) =>
      _storage.getString(_enabledKey(reminder)) == 'true';

  TimeOfDay timeOf(AdhkarReminder reminder) =>
      timeFromStorage(_storage.getString(_timeKey(reminder))) ??
      reminder.defaultTime;

  /// Whether to ask about the reminders: only until it is answered, or until
  /// one is turned on in the settings. Browsers can't schedule notifications.
  bool get shouldOffer =>
      !kIsWeb && _storage.getString(_offerAnsweredKey) != 'true';

  Future<void> declineOffer() => _storage.setString(_offerAnsweredKey, 'true');

  /// False, and nothing is saved, when the phone doesn't allow notifications.
  Future<bool> turnOn(AdhkarReminder reminder, TimeOfDay time) =>
      _turnOn({reminder: time});

  /// Like [turnOn], for every reminder at its own time.
  Future<bool> turnOnAll() => _turnOn({
        for (final reminder in AdhkarReminder.values)
          reminder: timeOf(reminder),
      });

  Future<bool> _turnOn(Map<AdhkarReminder, TimeOfDay> times) async {
    if (!await _notifications.requestPermissions()) return false;

    await _storage.setString(_offerAnsweredKey, 'true');
    for (final MapEntry(key: reminder, value: time) in times.entries) {
      await _storage.setString(_timeKey(reminder), timeToStorage(time));
      await _storage.setString(_enabledKey(reminder), 'true');
      await _schedule(reminder);
    }
    return true;
  }

  Future<void> turnOff(AdhkarReminder reminder) async {
    await _storage.setString(_enabledKey(reminder), 'false');
    await _notifications.cancel(reminder.notificationId);
  }

  /// Run when the app starts, for a new time zone or a restored phone, and
  /// when the language changes, because the text is stored with the schedule.
  Future<void> scheduleAll() async {
    for (final reminder in AdhkarReminder.values) {
      if (isOn(reminder)) await _schedule(reminder);
    }
  }

  Future<void> _schedule(AdhkarReminder reminder) {
    final language = SettingsRepository(_storage).languageCode ?? 'en';
    final l10n = lookupAppLocalizations(Locale(language));

    return _notifications.scheduleAdhkarReminder(
      id: reminder.notificationId,
      time: timeOf(reminder),
      title: switch (reminder) {
        AdhkarReminder.morning => l10n.adhkarReminderMorning,
        AdhkarReminder.evening => l10n.adhkarReminderEvening,
      },
      body: l10n.adhkarReminderMessage,
      channelName: l10n.adhkarRemindersTitle,
      adhkarId: AdhkarService.idMorningEvening,
    );
  }
}
