import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'medication_reminder.dart';

abstract interface class ReminderScheduler {
  Future<void> scheduleDaily(MedicationReminder reminder);

  Future<void> cancel(int id);
}

class NotificationService implements ReminderScheduler {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    timezone_data.initializeTimeZones();
    await _configureLocalTimezone();

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings: initializationSettings);

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    _initialized = true;
  }

  @override
  Future<void> scheduleDaily(MedicationReminder reminder) async {
    await initialize();
    const scheduleModes = [
      AndroidScheduleMode.alarmClock,
      AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];

    PlatformException? lastException;
    for (final scheduleMode in scheduleModes) {
      try {
        await _schedule(reminder, scheduleMode);
        return;
      } on PlatformException catch (exception) {
        lastException = exception;
      }
    }

    throw lastException!;
  }

  @override
  Future<void> cancel(int id) async {
    await initialize();
    await _plugin.cancel(id: id);
  }

  Future<void> _schedule(
    MedicationReminder reminder,
    AndroidScheduleMode scheduleMode,
  ) async {
    final scheduledDate = _nextInstanceOf(reminder.hour, reminder.minute);
    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'medication_alarm_v2',
        'Medicijn alarmen',
        channelDescription: 'Dagelijkse alarmen voor medicijnmomenten',
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        importance: Importance.max,
        priority: Priority.max,
        visibility: NotificationVisibility.public,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: reminder.id,
      title: 'Medicijn tijd',
      body: reminder.medicineType,
      payload: reminder.id.toString(),
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _configureLocalTimezone() async {
    try {
      final localTimezone = await FlutterTimezone.getLocalTimezone();
      timezone.setLocalLocation(_locationFor(localTimezone.identifier));
    } catch (_) {
      timezone.setLocalLocation(_locationFor('Europe/Brussels'));
    }
  }

  timezone.Location _locationFor(String identifier) {
    try {
      return timezone.getLocation(identifier);
    } catch (_) {
      if (identifier == 'Europe/Amsterdam') {
        return timezone.getLocation('Europe/Brussels');
      }
      rethrow;
    }
  }

  timezone.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = timezone.TZDateTime.now(timezone.local);
    var scheduledDate = timezone.TZDateTime(
      timezone.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
