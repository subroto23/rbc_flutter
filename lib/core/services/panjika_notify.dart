import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/features/panjika/almanac.dart';
import 'package:rbc_flutter_professional/features/panjika/engine.dart';
import 'package:timezone/timezone.dart' as tz;

/// দৈনিক পঞ্জিকা: সকাল ৬:৩০-এ আজকের, রাত ৮টায় আগামীকালের খবর।
/// ফোন নিজেই হিসাব করে সামনের [days] দিনের খবর সাজিয়ে রাখে, তাই ওয়েবসাইট বা ইন্টারনেট লাগে না।
/// অ্যাপ খুললেই তালিকা আবার পুরো হয়।
class PanjikaNotify extends ChangeNotifier {
  PanjikaNotify._();
  static final instance = PanjikaNotify._();

  static const days = 30;
  static const _firstId = 710000, _topic = 'panjika-daily';
  static const _key = 'panjikaNotify', _planKey = 'panjikaNotifyPlan';
  static const _storage = FlutterSecureStorage();
  static final _plugin = FlutterLocalNotificationsPlugin();

  bool enabled = true;

  /// অ্যাপ চালু হলে: ব্যবহারকারী বন্ধ না করে থাকলে সামনের খবরগুলো সাজায়।
  Future<void> start() async {
    enabled = await _storage.read(key: _key) != 'off';
    notifyListeners();
    await _plan();
    // আগে ওয়েবসাইট এই টপিকে খবর পাঠাত; এখন ফোন নিজে দেয়, তাই দুবার যেন না আসে
    await FirebaseMessaging.instance.unsubscribeFromTopic(_topic);
  }

  /// অনুমতি না পেলে false।
  Future<bool> turnOn() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return false;
    await _save(true);
    await _plan(force: true);
    return true;
  }

  Future<void> turnOff() async {
    await _save(false);
    await _clear();
  }

  /// জায়গা বা তিথির নিয়ম বদলালে
  Future<void> refresh() => _plan();

  Future<void> _save(bool on) async {
    enabled = on;
    await _storage.write(key: _key, value: on ? 'on' : 'off');
    notifyListeners();
  }

  Future<void> _clear() async {
    await _storage.delete(key: _planKey);
    for (var i = 0; i < days * 2; i++) {
      await _plugin.cancel(_firstId + i);
    }
  }

  Future<void> _plan({bool force = false}) async {
    if (!enabled) return;
    final a = Almanac();
    try {
      await a.load();
      final mode = await RbcNotificationService.scheduleMode();
      // সময়মতো বাজার অনুমতি বদলালেও আবার সাজাতে হয়
      final plan = '${mode.name}|${a.todayKey}|${a.place.name}|${a.place.lat}|${a.place.lon}|${a.rule}';
      if (!force && await _storage.read(key: _planKey) == plan) return;
      await _clear();
      for (final (i, n) in panjikaNews(a, days).indexed) {
        await _plugin.zonedSchedule(
          _firstId + i,
          n.title,
          n.body,
          tz.TZDateTime.from(n.at, tz.UTC),
          NotificationDetails(
            android: AndroidNotificationDetails(
              'panjika_daily',
              'প্রতিদিনের পঞ্জিকা',
              channelDescription: 'সকালে আজকের, রাতে আগামীকালের তিথি ও পূজা-পার্বণ',
              icon: 'ic_stat_rbc',
              importance: Importance.high,
              priority: Priority.high,
              tag: n.morning ? 'panjika-morning' : 'panjika-evening',
              styleInformation: BigTextStyleInformation(n.body),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          payload: jsonEncode({'link': '${AppConfig.websiteUrl}/panjika#/${n.morning ? 'panch' : 'home'}'}),
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
        // একটানা কাজে পর্দা যেন না আটকায়
        await Future<void>.delayed(Duration.zero);
      }
      await _storage.write(key: _planKey, value: plan);
    } finally {
      a.dispose();
    }
  }
}

typedef PanjikaNews = ({DateTime at, String title, String body, bool morning});

/// সামনের [days] দিনের খবর; সময় ওই জায়গার ঘড়িতে সকাল ৬:৩০ ও রাত ৮টা। চলে যাওয়া সময় বাদ।
List<PanjikaNews> panjikaNews(Almanac a, int days, {DateTime? now}) {
  const skip = {'marriage', 'muslim', 'divas'};
  final from = now ?? DateTime.now(), out = <PanjikaNews>[];
  String names(PDay x) => [for (final e in x.ev) if (!skip.contains(e.kind)) e.name].join(', ');
  DateTime at(PDay x, int hour, int minute) {
    final wall = DateTime.utc(x.y, x.m, x.d, hour, minute).millisecondsSinceEpoch.toDouble();
    return DateTime.fromMillisecondsSinceEpoch((wall - a.p.offMs(wall)).round(), isUtc: true);
  }

  for (var i = 0; i < days; i++) {
    final r = a.add(a.today, i), x = a.day(r), nr = a.add(r, 1), next = a.day(nr);
    String facts(PDay d) => 'তিথি: ${tithiName(d.ti)}, ${paksha(d.ti)} | নক্ষত্র: ${nakshatras[d.nak]}\nসূর্যোদয় সকাল ${a.clockOnly(d.sr)}, সূর্যাস্ত সন্ধ্যা ${a.clockOnly(d.ss)}';
    final today = names(x), tomorrow = names(next);
    out
      ..add((
        at: at(x, 6, 30),
        title: today.isEmpty ? 'আজ ${weekDays[x.wd]}, ${a.b(x, r.by)}' : 'আজ $today',
        body: '${weekDays[x.wd]}, ${a.g(x)} | ${a.b(x, r.by)}\n${facts(x)}${tomorrow.isEmpty ? '' : '\nআগামীকাল: $tomorrow'}',
        morning: true,
      ))
      ..add((
        at: at(x, 20, 0),
        title: tomorrow.isEmpty ? 'আগামীকাল ${weekDays[next.wd]}, ${a.b(next, nr.by)}' : 'আগামীকাল $tomorrow',
        body: '${a.g(next)}, ${weekDays[next.wd]} | ${a.b(next, nr.by)}\n${facts(next)}',
        morning: false,
      ));
  }
  return [for (final n in out) if (n.at.isAfter(from)) n];
}
