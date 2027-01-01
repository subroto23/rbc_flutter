import 'package:add_2_calendar/add_2_calendar.dart' as picker;
import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';

/// ক্যালেন্ডারে যোগ করার ফল
enum CalendarAdd {
  /// সরাসরি Google (বা ফোনের) ক্যালেন্ডারে জমা হয়েছে
  saved,

  /// ক্যালেন্ডার অ্যাপ বা Google Calendar-এর পাতা খুলেছে; ব্যবহারকারী সেখানে Save চাপবেন
  opened,

  failed,
}

class CalendarEntry {
  const CalendarEntry({required this.title, required this.date, this.description = '', this.allDay = false});

  final String title, description;

  /// ফোনের ঘড়িতে সময়; [allDay] হলে শুধু দিনটি ধরা হয়
  final DateTime date;
  final bool allDay;
}

/// সব ফোনে ইভেন্ট যোগ: আগে সরাসরি, না হলে ক্যালেন্ডার অ্যাপ, তাও না থাকলে Google Calendar-এর পাতা।
/// তাই অনুমতি না দিলে বা ফোনে Google অ্যাকাউন্ট ক্যালেন্ডারে যুক্ত না থাকলেও কাজ হয়।
class CalendarService {
  CalendarService({DeviceCalendarPlugin? device, Future<bool> Function(CalendarEntry)? openApp, Future<bool> Function(Uri)? openUrl})
      : _device = device ?? DeviceCalendarPlugin(),
        _openApp = openApp ?? _openCalendarApp,
        _openUrl = openUrl ?? ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  final DeviceCalendarPlugin _device;
  final Future<bool> Function(CalendarEntry) _openApp;
  final Future<bool> Function(Uri) _openUrl;

  Future<bool> allowed() async {
    final has = await _device.hasPermissions();
    if (has.isSuccess && has.data == true) return true;
    final asked = await _device.requestPermissions();
    return asked.isSuccess && asked.data == true;
  }

  Future<CalendarAdd> add(CalendarEntry e) async {
    if (await _try(() => _save(e))) return CalendarAdd.saved;
    if (await _try(() => _openApp(e))) return CalendarAdd.opened;
    if (await _try(() => _openUrl(googleUrl(e)))) return CalendarAdd.opened;
    return CalendarAdd.failed;
  }

  static Future<bool> _try(Future<bool> Function() job) async {
    try {
      return await job();
    } catch (error) {
      debugPrint('calendar: $error');
      return false;
    }
  }

  Future<bool> _save(CalendarEntry e) async {
    if (!await allowed()) return false;
    final calendar = pickCalendar((await _device.retrieveCalendars()).data ?? const <Calendar>[]);
    if (calendar == null) return false;
    final (start, end) = span(e);
    final result = await _device.createOrUpdateEvent(Event(
      calendar.id,
      title: e.title,
      description: e.description.isEmpty ? 'রূপসী বাংলা ক্লাব ইভেন্ট' : e.description,
      start: start,
      end: end,
      allDay: e.allDay,
      reminders: e.allDay
          // সারাদিনের ইভেন্টে সময় গোনা শুরু রাত ১২টা থেকে: আগের দিন সকাল ৯টা
          ? [Reminder(minutes: 15 * 60)]
          : [Reminder(minutes: 24 * 60), Reminder(minutes: 60)],
    ));
    return result?.isSuccess == true && result?.data != null;
  }

  /// যে ক্যালেন্ডারে রাখলে Google Calendar-এ দেখা যায়। শুধু ফোনের ভেতরের (local) ক্যালেন্ডার
  /// থাকলে null: সেখানে রাখলে ইভেন্ট জমা হয়েও Google-এ কখনো আসে না।
  static Calendar? pickCalendar(List<Calendar> all) {
    final open = [for (final c in all) if (c.isReadOnly != true && (c.id ?? '').isNotEmpty) c];
    bool google(Calendar c) => c.accountType == 'com.google';
    bool main(Calendar c) => c.isDefault == true;
    for (final fits in <bool Function(Calendar)>[
      (c) => google(c) && main(c),
      (c) => google(c) && c.name == c.accountName,
      google,
      // Outlook, Samsung বা Xiaomi অ্যাকাউন্টের মূল ক্যালেন্ডার
      (c) => main(c) && !(c.accountType ?? 'LOCAL').toUpperCase().contains('LOCAL'),
    ]) {
      for (final c in open) {
        if (fits(c)) return c;
      }
    }
    return null;
  }

  /// সারাদিনের ইভেন্ট Android UTC মাঝরাত থেকে চায়, না হলে এক দিন সরে যায়।
  static (tz.TZDateTime, tz.TZDateTime) span(CalendarEntry e) {
    final d = e.date;
    if (e.allDay) return (tz.TZDateTime.utc(d.year, d.month, d.day), tz.TZDateTime.utc(d.year, d.month, d.day + 1));
    return (tz.TZDateTime.from(d, _zone(d)), tz.TZDateTime.from(d.add(const Duration(hours: 1)), _zone(d)));
  }

  static tz.Location _zone(DateTime d) => d.timeZoneOffset == const Duration(hours: 6) ? tz.getLocation('Asia/Dhaka') : tz.UTC;

  /// ক্যালেন্ডার থেকে পড়া সময়, ফোনের ঘড়িতে
  static DateTime? localTime(tz.TZDateTime? at, {bool allDay = false}) => at == null
      ? null
      : allDay
          ? DateTime(at.year, at.month, at.day)
          : DateTime.fromMillisecondsSinceEpoch(at.millisecondsSinceEpoch);

  static Future<bool> _openCalendarApp(CalendarEntry e) {
    final d = e.date;
    return picker.Add2Calendar.addEvent2Cal(picker.Event(
      title: e.title,
      description: e.description,
      startDate: e.allDay ? DateTime.utc(d.year, d.month, d.day) : d,
      endDate: e.allDay ? DateTime.utc(d.year, d.month, d.day + 1) : d.add(const Duration(hours: 1)),
      allDay: e.allDay,
    ));
  }

  static Uri googleUrl(CalendarEntry e) {
    String two(int n) => n.toString().padLeft(2, '0');
    String day(DateTime d) => '${d.year}${two(d.month)}${two(d.day)}';
    String time(DateTime d) => '${day(d)}T${two(d.hour)}${two(d.minute)}00Z';
    final d = e.date, utc = d.toUtc();
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': e.title,
      'dates': e.allDay ? '${day(d)}/${day(DateTime(d.year, d.month, d.day + 1))}' : '${time(utc)}/${time(utc.add(const Duration(hours: 1)))}',
      if (e.description.isNotEmpty) 'details': e.description,
    });
  }
}
