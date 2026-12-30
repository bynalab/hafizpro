import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafiz_test/services/notification_service.dart';

import '../test_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('The daily notification never opens the "Alarms & reminders" page',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'canScheduleExactNotifications' => false,
          'getNotificationAppLaunchDetails' => null,
          'pendingNotificationRequests' => <Map<String, Object?>>[],
          _ => true,
        };
      },
    );

    await NotificationService(storage: MockIStorageService())
        .scheduleDailyMotivation(const TimeOfDay(hour: 9, minute: 0));

    expect(calls, contains('zonedSchedule'));
    expect(calls, isNot(contains('requestExactAlarmsPermission')));
  });
}
