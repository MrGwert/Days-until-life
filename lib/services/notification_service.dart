import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

    // Уведомления планируются по одному на каждый день, чтобы число дней
    // в тексте менялось ежедневно. Android не пересчитывает текст повторяющегося
    // уведомления автоматически.
    const reminderHorizonDays = 365;
    final now = tz.TZDateTime.now(tz.local);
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

    for (var dayIndex = 0; dayIndex < reminderHorizonDays; dayIndex++) {
      await _plugin.cancel(id: _dailyReminderId + dayIndex);
    }

    final isRetired = profile.mode == PensionMode.retired;
    for (var dayIndex = 0; dayIndex < reminderHorizonDays; dayIndex++) {
      final scheduledDate = tz.TZDateTime(
        tz.local,
        firstDate.year,
        firstDate.month,
        firstDate.day + dayIndex,
        profile.notificationHour,
        profile.notificationMinute,
      );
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
            channelDescription: 'Одно ежедневное напоминание о вашем счётчике.',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelDailyReminder() async {
    for (var dayIndex = 0; dayIndex < 365; dayIndex++) {
      await _plugin.cancel(id: _dailyReminderId + dayIndex);
    }
  }
}
