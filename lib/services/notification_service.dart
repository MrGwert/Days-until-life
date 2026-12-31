import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/pension_calculator.dart';
import '../data/pension_profile.dart';

/// Настраивает ежедневное локальное напоминание на устройстве.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1001;
  static const String _channelId = 'daily_pension_reminder';
  static const String _channelName = 'Ежедневное напоминание';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final deviceTimeZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(deviceTimeZone.identifier));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  Future<bool> areNotificationsEnabled() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<void> scheduleDailyReminder(PensionProfile profile) async {
    await initialize();

    final preferences = SharedPreferencesAsync();
    final now = tz.TZDateTime.now(tz.local);
    const reminderHorizonDays = 30;
    const migrationKey = 'notification_schedule_v2_migrated';
    const profileKey = 'notification_schedule_v2_profile';
    const untilKey = 'notification_schedule_v2_until';

    // Удаляем прежний график из сотен уведомлений только один раз.
    if ((await preferences.getBool(migrationKey)) != true) {
      await _plugin.cancelAll();
      await preferences.setBool(migrationKey, true);
    }

    final profileSignature = [
      profile.mode.name,
      profile.birthDate.toIso8601String(),
      profile.gender.name,
      profile.pensionDate.toIso8601String(),
      profile.customPensionDate.toString(),
      profile.notificationHour.toString(),
      profile.notificationMinute.toString(),
    ].join('|');
    final previousSignature = await preferences.getString(profileKey);
    final scheduledUntilMillis = await preferences.getInt(untilKey);
    final scheduleStillHasReserve = scheduledUntilMillis != null &&
        scheduledUntilMillis >
            now.add(const Duration(days: 7)).millisecondsSinceEpoch;

    // Не пересоздаём уведомления при каждом обычном запуске приложения.
    if (previousSignature == profileSignature && scheduleStillHasReserve) {
      return;
    }

    if (previousSignature != profileSignature) {
      for (var dayIndex = 0; dayIndex < reminderHorizonDays; dayIndex++) {
        await _plugin.cancel(id: _dailyReminderId + dayIndex);
      }
    }

    var firstDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      profile.notificationHour,
      profile.notificationMinute,
    );
    if (!firstDate.isAfter(now)) {
      firstDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        profile.notificationHour,
        profile.notificationMinute,
      );
    }

    final isRetired = profile.mode == PensionMode.retired;
    tz.TZDateTime lastScheduledDate = firstDate;
    for (var dayIndex = 0; dayIndex < reminderHorizonDays; dayIndex++) {
      final scheduledDate = tz.TZDateTime(
        tz.local,
        firstDate.year,
        firstDate.month,
        firstDate.day + dayIndex,
        profile.notificationHour,
        profile.notificationMinute,
      );
      lastScheduledDate = scheduledDate;
      final calendarDate = DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
      );
      final daysRaw = isRetired
          ? PensionCalculator.daysBetween(profile.pensionDate, calendarDate)
          : PensionCalculator.daysBetween(calendarDate, profile.pensionDate);
      final days = daysRaw < 0 ? 0 : daysRaw;
      final title = isRetired ? 'Ваши дни на пенсии' : 'Дней до пенсии';
      final body = isRetired
          ? (days == 0
              ? 'Сегодня ваш первый день на пенсии!'
              : 'Вы на пенсии уже $days дн. Хорошего дня!')
          : (days == 0
              ? 'Сегодня ваша предварительная дата выхода на пенсию!'
              : 'До пенсии осталось $days дн. Хорошего дня!');

      await _plugin.zonedSchedule(
        id: _dailyReminderId + dayIndex,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Одно ежедневное напоминание о счётчике.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }

    await preferences.setString(profileKey, profileSignature);
    await preferences.setInt(untilKey, lastScheduledDate.millisecondsSinceEpoch);
  }

  Future<void> cancelDailyReminder() async {
    await _plugin.cancelAll();
    final preferences = SharedPreferencesAsync();
    await preferences.remove('notification_schedule_v2_profile');
    await preferences.remove('notification_schedule_v2_until');
  }
}
