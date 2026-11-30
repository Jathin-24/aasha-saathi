import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';

/// Android/iOS scheduled medicine reminders. Web intentionally uses the in-app
/// reminder fallback because browser background scheduling is not guaranteed.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionRequested = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<void> requestPermission() async {
    if (kIsWeb || !_initialized || _permissionRequested) return;
    _permissionRequested = true;
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    await _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> scheduleMedicines(List<Medicine> medicines, {required String language, bool mealReminders = true, bool dailySummary = true}) async {
    if (kIsWeb || !_initialized) return;
    await requestPermission();
    await _plugin.cancelAll();
    for (final medicine in medicines.where((m) => m.active)) {
      for (final time in medicine.times) {
        final parts = time.split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) continue;
        final now = tz.TZDateTime.now(tz.local);
        var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
        if (!scheduled.isAfter(now)) scheduled = scheduled.add(const Duration(days: 1));
        final text = switch (language) {
          'te' => 'అమ్మా, ${medicine.name} వేసుకునే సమయం అయింది.',
          'hi' => 'अम्मा, ${medicine.name} लेने का समय हो गया है।',
          _ => 'It is time to take ${medicine.name}.',
        };
        final id = (medicine.id.hashCode ^ (hour * 60 + minute)) & 0x7fffffff;
        await _plugin.zonedSchedule(
          id, 'Aasha Saathi medicine reminder', text, scheduled,
          const NotificationDetails(
            android: AndroidNotificationDetails('medicine_reminders', 'Medicine reminders', channelDescription: 'Daily medicine schedule reminders', importance: Importance.high, priority: Priority.high),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    }
    if (mealReminders) {
      const mealTimes = [(8, 30, 'Breakfast'), (13, 0, 'Lunch'), (19, 30, 'Dinner')];
      for (var i = 0; i < mealTimes.length; i++) {
        final (hour, minute, meal) = mealTimes[i];
        final now = tz.TZDateTime.now(tz.local);
        var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
        if (!scheduled.isAfter(now)) scheduled = scheduled.add(const Duration(days: 1));
        final body = switch (language) {
          'te' => 'అమ్మా, $meal సమయం అయింది. భోజనం చేశారా?',
          'hi' => 'अम्मा, $meal का समय हो गया है। क्या आपने खाना खाया?',
          _ => 'It is time for $meal. Have you had your meal?',
        };
        await _plugin.zonedSchedule(91000 + i, 'Aasha Saathi meal reminder', body, scheduled,
          const NotificationDetails(android: AndroidNotificationDetails('meal_reminders', 'Meal reminders', channelDescription: 'Optional daily meal reminders', importance: Importance.defaultImportance), iOS: DarwinNotificationDetails()),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time);
      }
    }
    if (dailySummary) {
      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, 20);
      if (!scheduled.isAfter(now)) scheduled = scheduled.add(const Duration(days: 1));
      final body = switch (language) {
        'te' => 'అమ్మా, ఈ రోజు సంగ్రహాన్ని చూడటానికి Aasha Saathi తెరవండి.',
        'hi' => 'आज का सारांश देखने के लिए Aasha Saathi खोलें।',
        _ => 'Open Aasha Saathi to review today’s summary.',
      };
      await _plugin.zonedSchedule(91999, 'Aasha Saathi evening summary', body, scheduled,
        const NotificationDetails(android: AndroidNotificationDetails('daily_summary', 'Daily summary', channelDescription: 'Optional evening summary reminder'), iOS: DarwinNotificationDetails()),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time);
    }
  }
}
