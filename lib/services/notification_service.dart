import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/reminder_settings_repository.dart';
import '../models/reminder_settings.dart';

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  static const _reminderNotificationId = 1001;

  final _plugin = FlutterLocalNotificationsPlugin();
  final _reminderSettingsRepository = ReminderSettingsRepository();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTimezone.identifier));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    // Permission is requested explicitly (see requestPermission) only when the
    // user opts into a reminder, not unconditionally on every app launch.
    const macInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit, macOS: macInit),
    );
    _initialized = true;
  }

  /// Reads the persisted settings and re-arms (or clears) the reminder.
  /// Safe to call on every cold start to recover from an Android reboot,
  /// which clears any previously-scheduled alarm.
  Future<void> rescheduleFromSaved() async {
    final settings = await _reminderSettingsRepository.get();
    await scheduleReminder(settings);
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (Platform.isMacOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true, badge: true);
      return granted ?? true;
    }
    return true;
  }

  Future<void> scheduleReminder(ReminderSettings settings) async {
    await cancelReminder();
    if (settings.frequency == ReminderFrequency.none) return;

    await _plugin.zonedSchedule(
      id: _reminderNotificationId,
      title: 'Time to create an invoice',
      body: "It's time to bill — create your next invoice in BillCraft.",
      scheduledDate: _nextOccurrence(settings),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'invoice_reminders',
          'Invoice Reminders',
          importance: Importance.defaultImportance,
        ),
        macOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: switch (settings.frequency) {
        ReminderFrequency.daily => DateTimeComponents.time,
        ReminderFrequency.weekly => DateTimeComponents.dayOfWeekAndTime,
        ReminderFrequency.monthly => DateTimeComponents.dayOfMonthAndTime,
        ReminderFrequency.none => null,
      },
    );
  }

  Future<void> cancelReminder() => _plugin.cancel(id: _reminderNotificationId);

  tz.TZDateTime _nextOccurrence(ReminderSettings settings) {
    final now = tz.TZDateTime.now(tz.local);
    final hour = settings.dateTime.hour;
    final minute = settings.dateTime.minute;

    switch (settings.frequency) {
      case ReminderFrequency.daily:
        var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
        if (next.isBefore(now)) next = next.add(const Duration(days: 1));
        return next;

      case ReminderFrequency.weekly:
        var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
        while (next.weekday != settings.dateTime.weekday || next.isBefore(now)) {
          next = next.add(const Duration(days: 1));
        }
        return next;

      case ReminderFrequency.monthly:
        // Clamp to the last valid day of the target month (e.g. day 31 in a
        // 30-day month becomes day 30) rather than building full calendar
        // skip-month logic.
        var target = DateTime(now.year, now.month + 1, 0); // last day of this month
        final day = settings.dateTime.day > target.day ? target.day : settings.dateTime.day;
        var next = tz.TZDateTime(tz.local, now.year, now.month, day, hour, minute);
        if (next.isBefore(now)) {
          final lastDayNextMonth = DateTime(now.year, now.month + 2, 0).day;
          final nextDay = settings.dateTime.day > lastDayNextMonth ? lastDayNextMonth : settings.dateTime.day;
          next = tz.TZDateTime(tz.local, now.year, now.month + 1, nextDay, hour, minute);
        }
        return next;

      case ReminderFrequency.none:
        throw StateError('scheduleReminder should not call _nextOccurrence for ReminderFrequency.none');
    }
  }
}
