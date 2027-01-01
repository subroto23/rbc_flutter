import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class RbcNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings(
      'ic_stat_rbc',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  /// সময়মতো বাজার অনুমতি থাকলে ঠিক সময়ে, না থাকলে Android নিজের সুবিধামতো (দেরি হতে পারে)
  static Future<AndroidScheduleMode> scheduleMode() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final exact = await android?.canScheduleExactNotifications() ?? false;
    return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// আগের দিন মনে করায়; সেই সময় পেরিয়ে গেলে অনুষ্ঠানের এক ঘণ্টা আগে।
  /// সারাদিনের উৎসবে আগের দিন সকাল ৯টা, না হলে সেদিন সকাল ৭টা। সব সময় পেরোলে null।
  static ({DateTime at, String day})? reminderTime(DateTime event, {bool allDay = false, DateTime? now}) {
    final from = now ?? DateTime.now(), d = event;
    final options = allDay
        ? [(at: DateTime(d.year, d.month, d.day - 1, 9), day: 'আগামীকাল'), (at: DateTime(d.year, d.month, d.day, 7), day: 'আজ')]
        : [
            (at: d.subtract(const Duration(days: 1)), day: 'আগামীকাল'),
            (at: d.subtract(const Duration(hours: 1)), day: 'এক ঘণ্টা পর'),
          ];
    for (final o in options) {
      if (o.at.isAfter(from)) return o;
    }
    return null;
  }

  /// মনে করানোর সময় ঠিক করা গেলে true।
  static Future<bool> scheduleEventReminder({
    required String title,
    required DateTime eventDate,
    bool allDay = false,
    String? note,
  }) async {
    final when = reminderTime(eventDate, allDay: allDay);
    if (when == null) return false;

    final extra = (note ?? '').trim();
    await _plugin.zonedSchedule(
      Object.hash(title, eventDate.millisecondsSinceEpoch) & 0x3fffffff,
      'রূপসী বাংলা ক্লাব',
      '${when.day} "$title"${extra.isEmpty ? '' : '। বিস্তারিত: $extra'}',
      tz.TZDateTime.from(when.at, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'rbc_event_reminders',
          'RBC Event Reminders',
          channelDescription: 'রূপসী বাংলা ক্লাব ইভেন্ট রিমাইন্ডার',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: await scheduleMode(),
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
    return true;
  }

  /// নোটিফিকেশন ঠিকমতো আসে কি না দেখার জন্য শুধু এই ফোনে একটি পরীক্ষা, [after] পরে
  static Future<void> scheduleTest(Duration after) async => _plugin.zonedSchedule(
        719999,
        'পরীক্ষা সফল',
        'এই ফোনে নোটিফিকেশন ঠিকমতো আসছে।',
        tz.TZDateTime.now(tz.UTC).add(after),
        const NotificationDetails(
          android: AndroidNotificationDetails('rbc_event_reminders', 'RBC Event Reminders', importance: Importance.max, priority: Priority.high),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: await scheduleMode(),
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
}
