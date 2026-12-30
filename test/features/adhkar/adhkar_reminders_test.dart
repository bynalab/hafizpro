import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_reminders.dart';
import 'package:hafiz_test/features/adhkar/data/adhkar_service.dart';
import 'package:hafiz_test/features/settings/data/settings_repository.dart';
import 'package:hafiz_test/services/storage/abstract_storage_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

import '../../test_helper.dart';

void main() {
  late IStorageService storage;
  late MockNotificationService notifications;
  late AdhkarReminders reminders;
  late List<(int, TimeOfDay, String)> scheduled;

  setUpAll(() => registerFallbackValue(const TimeOfDay(hour: 0, minute: 0)));

  setUp(() async {
    await setupTestStorage();
    storage = await openTestStorage();
    scheduled = [];
    notifications = MockNotificationService();
    when(() => notifications.requestPermissions())
        .thenAnswer((_) async => true);
    when(() => notifications.cancel(any())).thenAnswer((_) async {});
    when(
      () => notifications.scheduleAdhkarReminder(
        id: any(named: 'id'),
        time: any(named: 'time'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        channelName: any(named: 'channelName'),
        adhkarId: AdhkarService.idMorningEvening,
      ),
    ).thenAnswer((call) async {
      scheduled.add((
        call.namedArguments[#id] as int,
        call.namedArguments[#time] as TimeOfDay,
        call.namedArguments[#title] as String,
      ));
    });
    reminders = AdhkarReminders(storage, notifications);
  });

  const five = TimeOfDay(hour: 5, minute: 5);

  test('both are off to begin with, and nothing is scheduled', () async {
    expect(AdhkarReminder.values.where(reminders.isOn), isEmpty);
    expect(
      reminders.timeOf(AdhkarReminder.morning),
      const TimeOfDay(hour: 6, minute: 0),
    );
    expect(
      reminders.timeOf(AdhkarReminder.evening),
      const TimeOfDay(hour: 17, minute: 0),
    );

    await reminders.scheduleAll();
    expect(scheduled, isEmpty);
    verifyNever(() => notifications.requestPermissions());
  });

  test('is still on, at the same time, after a restart', () async {
    expect(await reminders.turnOn(AdhkarReminder.morning, five), isTrue);
    expect(scheduled, [(1002, five, 'Morning adhkar')]);

    await Hive.close();
    scheduled.clear();
    clearInteractions(notifications);
    reminders = AdhkarReminders(await openTestStorage(), notifications);

    expect(reminders.isOn(AdhkarReminder.morning), isTrue);
    expect(reminders.isOn(AdhkarReminder.evening), isFalse);
    await reminders.scheduleAll();
    expect(scheduled, [(1002, five, 'Morning adhkar')]);
    // Opening the app never asks for permission.
    verifyNever(() => notifications.requestPermissions());
  });

  test('stays off when notifications are not allowed', () async {
    when(() => notifications.requestPermissions())
        .thenAnswer((_) async => false);

    expect(await reminders.turnOn(AdhkarReminder.evening, five), isFalse);
    expect(reminders.isOn(AdhkarReminder.evening), isFalse);
    expect(scheduled, isEmpty);
  });

  test('turning one off cancels only that one and remembers its time',
      () async {
    await reminders.turnOn(AdhkarReminder.morning, five);
    await reminders.turnOn(AdhkarReminder.evening, five);

    await reminders.turnOff(AdhkarReminder.morning);

    verify(() => notifications.cancel(1002)).called(1);
    verifyNever(() => notifications.cancel(1003));
    expect(reminders.isOn(AdhkarReminder.morning), isFalse);
    expect(reminders.isOn(AdhkarReminder.evening), isTrue);
    expect(reminders.timeOf(AdhkarReminder.morning), five);
  });

  test('uses the language of the app', () async {
    await reminders.turnOn(AdhkarReminder.evening, five);
    await SettingsRepository(storage).setLanguageCode('ar');
    scheduled.clear();

    await reminders.scheduleAll();
    expect(scheduled, [(1003, five, 'أذكار المساء')]);
  });
}
