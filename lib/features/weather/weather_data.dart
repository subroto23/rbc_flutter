import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

typedef WxPlace = ({String name, double lat, double lon});
typedef WxHour = ({int hour, double temp, int? code, double? rain, bool day});
typedef WxDay = ({String date, int? code, double? max, double? min, double? rain, String sunrise, String sunset, double? uv});

const homePlace = (name: 'কাদিরদী, বোয়ালমারী', lat: 23.42, lon: 89.7);
const List<WxPlace> wxPlaces = [
  homePlace,
  (name: 'বোয়ালমারী', lat: 23.39, lon: 89.69),
  (name: 'ফরিদপুর', lat: 23.61, lon: 89.84),
  (name: 'ঢাকা', lat: 23.81, lon: 90.41),
  (name: 'চট্টগ্রাম', lat: 22.36, lon: 91.78),
  (name: 'খুলনা', lat: 22.85, lon: 89.54),
  (name: 'রাজশাহী', lat: 24.37, lon: 88.6),
  (name: 'সিলেট', lat: 24.89, lon: 91.87),
  (name: 'বরিশাল', lat: 22.7, lon: 90.37),
  (name: 'রংপুর', lat: 25.74, lon: 89.25),
  (name: 'ময়মনসিংহ', lat: 24.75, lon: 90.41),
  (name: 'গোপালগঞ্জ', lat: 23.01, lon: 89.83),
  (name: 'মাগুরা', lat: 23.49, lon: 89.42),
];
bool samePlace(WxPlace a, WxPlace b) => (a.lat - b.lat).abs() < .005 && (a.lon - b.lon).abs() < .005;

double? _n(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
Object? _at(Object? list, int i) => list is List && i < list.length ? list[i] : null;
String _hm(Object? v) => '${v ?? ''}'.length >= 16 ? '$v'.substring(11, 16) : '';

WxPlace? placeOf(Object? v) {
  final p = mapOf(v), lat = _n(p['lat']), lon = _n(p['lon']);
  return lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180 ? null : (name: truthy(p['name']) ? '${p['name']}' : 'নির্বাচিত জায়গা', lat: lat, lon: lon);
}

class Weather {
  Weather._(this.temp, this.feels, this.humidity, this.wind, this.code, this.day, this.hours, this.days);

  final double temp;
  final double? feels, humidity, wind;
  final int? code;
  final bool day;
  final List<WxHour> hours;
  final List<WxDay> days;

  /// সার্ভারের উত্তর যাচাই করে পড়া; তাপমাত্রা না থাকলে null
  static Weather? parse(Object? json) {
    final j = mapOf(json), c = mapOf(j['current']), h = mapOf(j['hourly']), d = mapOf(j['daily']);
    final temp = _n(c['temperature_2m']);
    if (temp == null) return null;
    final times = h['time'] is List ? h['time'] as List : const [], now = '${c['time'] ?? ''}'.padRight(13).substring(0, 13);
    final at = times.indexWhere((t) => '$t'.startsWith(now)), from = at < 0 ? 1 : at + 1;
    return Weather._(temp, _n(c['apparent_temperature']), _n(c['relative_humidity_2m']), _n(c['wind_speed_10m']), _n(c['weather_code'])?.toInt(), c['is_day'] != 0, [
      for (var i = from; i < times.length && i < from + 12; i++)
        if (_n(_at(h['temperature_2m'], i)) case final double t)
          if (int.tryParse('${times[i]}'.padRight(13).substring(11, 13)) case final int hour)
            (hour: hour, temp: t, code: _n(_at(h['weather_code'], i))?.toInt(), rain: _n(_at(h['precipitation_probability'], i)), day: _at(h['is_day'], i) != 0),
    ], [
      for (final (i, t) in (d['time'] is List ? d['time'] as List : const []).indexed)
        if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch('$t'))
          (
            date: '$t',
            code: _n(_at(d['weather_code'], i))?.toInt(),
            max: _n(_at(d['temperature_2m_max'], i)),
            min: _n(_at(d['temperature_2m_min'], i)),
            rain: _n(_at(d['precipitation_probability_max'], i)),
            sunrise: _hm(_at(d['sunrise'], i)),
            sunset: _hm(_at(d['sunset'], i)),
            uv: _n(_at(d['uv_index_max'], i)),
          ),
    ]);
  }
}

/// WMO কোড থেকে বাংলা বর্ণনা ও ধরন
(String, String) describe(int? code) => switch (code) {
      null => ('মেঘলা', 'cloud'),
      0 => ('পরিষ্কার আকাশ', 'clear'),
      <= 2 => ('আংশিক মেঘলা', 'partly'),
      3 => ('মেঘলা আকাশ', 'cloud'),
      45 || 48 => ('কুয়াশা', 'fog'),
      >= 51 && <= 57 => ('গুঁড়ি গুঁড়ি বৃষ্টি', 'rain'),
      >= 61 && <= 67 => (code >= 65 ? 'ভারী বৃষ্টি' : 'বৃষ্টি', 'rain'),
      >= 71 && <= 77 => ('তুষারপাত', 'fog'),
      >= 80 && <= 82 => ('থেমে থেমে বৃষ্টি', 'rain'),
      >= 95 => ('বজ্রসহ বৃষ্টি', 'storm'),
      _ => ('মেঘলা', 'cloud'),
    };

String weatherTip(Weather w) {
  final d = w.days.firstOrNull, kind = describe(w.code).$2;
  if (kind == 'storm') return 'বজ্রপাতের সম্ভাবনা আছে। খোলা মাঠ ও উঁচু গাছের নিচে থাকবেন না।';
  if (kind == 'rain' || (d?.rain ?? 0) >= 60) return 'বৃষ্টির সম্ভাবনা বেশি। বাইরে গেলে ছাতা সঙ্গে রাখুন।';
  if ((w.feels ?? 0) >= 36) return 'খুব গরম। বেশি করে পানি পান করুন, দুপুরের রোদ এড়িয়ে চলুন।';
  if ((d?.uv ?? 0) >= 8) return 'রোদের তেজ বেশি। দুপুরে ছাতা বা টুপি ব্যবহার করুন।';
  if ((d?.min ?? 99) <= 12) return 'ঠান্ডা পড়েছে। ভোরে ও রাতে গরম কাপড় পরুন।';
  if (kind == 'fog') return 'কুয়াশা আছে। রাস্তায় সাবধানে চলাচল করুন।';
  return 'আবহাওয়া মোটামুটি স্বাভাবিক। দিনটি ভালো কাটুক।';
}

/// Open-Meteo (ফ্রি, চাবি লাগে না)। ক্লাবের সার্ভারের ক্লায়েন্ট নয়, তাই লগইনের টোকেন এখানে যায় না।
class WeatherApi {
  WeatherApi._();

  static final _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 10)));
  static const _store = FlutterSecureStorage(), _key = 'weather_place';

  static Future<Weather> get(WxPlace p) async {
    final r = await _dio.get<dynamic>('https://api.open-meteo.com/v1/forecast?latitude=${p.lat}&longitude=${p.lon}'
        '&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,weather_code,wind_speed_10m'
        '&hourly=temperature_2m,weather_code,precipitation_probability,is_day'
        '&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max'
        '&timezone=auto&forecast_days=7');
    return Weather.parse(r.data) ?? (throw const FormatException('weather'));
  }

  static Future<List<WxPlace>> search(String q) async {
    final r = await _dio.get<dynamic>('https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeQueryComponent(q.trim())}&count=8&language=bn&format=json');
    return [
      for (final x in maps(mapOf(r.data)['results']))
        if (placeOf({'name': joinParts([x['name'], x['admin1'], x['country']], ', '), 'lat': x['latitude'], 'lon': x['longitude']}) case final WxPlace p) p,
    ];
  }

  static Future<WxPlace> saved() async {
    try {
      return placeOf(jsonDecode(await _store.read(key: _key) ?? 'null')) ?? homePlace;
    } catch (e) {
      debugPrint('weather place: $e');
      return homePlace;
    }
  }

  static void save(WxPlace p) => _store.write(key: _key, value: jsonEncode({'name': p.name, 'lat': p.lat, 'lon': p.lon})).catchError((Object e) => debugPrint('weather place: $e'));
}
