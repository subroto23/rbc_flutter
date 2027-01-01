import 'dart:math' as math;

import 'package:rbc_flutter_professional/features/panjika/engine.dart';

/// হোমের দৃশ্য: উৎসব থাকলে তার, না থাকলে ওই সময়ের আকাশ।
enum Scene {
  sky,
  // বাংলাদেশের দিবস ও সবার উৎসব
  boishakh, newYear, flag, shaheed, candles, may, spring, harvest, eid, christmas, //
  // পূজা ও হিন্দু উৎসব
  durga, diwali, kali, saraswati, dol, lakshmi, rath, shiva, krishna, ganesh, kites, manasa, ganga, purnima, vishnu, ram, hanuman, mangal, puja,
}

/// ক্লাবের গ্রাম (কাদিরদী, বোয়ালমারী, ফরিদপুর): সূর্য ওঠা-ডোবার সময় এখানকার।
final clubPanjika = Panjika(lat: 23.3933, lon: 89.6861);

class DayTheme {
  const DayTheme({required this.scene, required this.greeting, required this.date, required this.occasion, required this.sunrise, required this.sunset, required this.sun, required this.morning, required this.moonAge, this.moonUp});

  final Scene scene;

  /// 'ঈদ মোবারক', 'শুভ সকাল'…; [occasion] ফাঁকা হলে সাধারণ দিন
  final String greeting, date, occasion, sunrise, sunset;

  bool get festive => scene != Scene.sky;

  /// গ্রামের আকাশে সূর্য এখন ঠিক যেখানে: পূর্ব (-১) থেকে পশ্চিম (১), আর দিগন্ত থেকে কত ডিগ্রি উপরে (রাতে ঋণাত্মক)
  final ({double side, double alt}) sun;

  /// সূর্য উঠছে (দুপুরের আগে) না নামছে
  final bool morning;

  /// আকাশে চাঁদ থাকলে উদয় (০) থেকে অস্তের (১) কোথায়; না থাকলে null
  final double? moonUp;

  /// চাঁদের বয়স, ০ থেকে ৩০ তিথি
  final double moonAge;

  static (PDay, int)? _find(DateTime bd) {
    final guess = bd.month > 4 || (bd.month == 4 && bd.day >= 15) ? bd.year - 593 : bd.year - 594;
    final key = bd.year * 10000 + bd.month * 100 + bd.day;
    for (final by in [guess, guess - 1, guess + 1]) {
      for (final x in clubPanjika.year(by)) {
        if (x.key == key) return (x, by);
      }
    }
    return null;
  }

  /// সূর্যের অবস্থান (প্রায় ০.১ ডিগ্রি পর্যন্ত ঠিক)
  static ({double side, double alt, bool morning}) sunAt(double jd) {
    const rad = math.pi / 180;
    final n = jd - 2451545, g = (357.529 + .98560028 * n) * rad, l = (280.459 + .98564736 * n + 1.915 * math.sin(g) + .02 * math.sin(2 * g)) * rad, e = 23.439 * rad;
    final ra = math.atan2(math.cos(e) * math.sin(l), math.cos(l)), dec = math.asin(math.sin(e) * math.sin(l));
    final hour = (280.46062 + 360.98564737 * n + 89.6861) * rad - ra, lat = 23.3933 * rad;
    return (
      side: math.cos(dec) * math.sin(hour),
      alt: math.asin(math.sin(lat) * math.sin(dec) + math.cos(lat) * math.cos(dec) * math.cos(hour)) / rad,
      morning: math.sin(hour) < 0,
    );
  }

  static double? _moonAt(DateTime bd, double jd) {
    double? last;
    for (final k in [-1, 0]) {
      final d = bd.add(Duration(days: k)), up = clubPanjika.moon(d.year, d.month, d.day);
      if (up != null && up <= jd) last = up;
    }
    if (last == null) return null;
    for (final k in [-1, 0, 1]) {
      final d = bd.add(Duration(days: k)), down = clubPanjika.moon(d.year, d.month, d.day, set: true);
      if (down != null && down > last) return jd < down ? (jd - last) / (down - last) : null;
    }
    return null;
  }

  static DayTheme of(DateTime now) {
    final bd = now.toUtc().add(const Duration(hours: 6));
    final (today, by) = _find(bd)!;
    final yesterday = _find(bd.subtract(const Duration(days: 1)))!.$1;
    final jd = now.toUtc().millisecondsSinceEpoch / 86400000 + 2440587.5, sun = sunAt(jd);
    final (scene, wish, occasion) = _occasion(today, yesterday) ?? (Scene.sky, '', '');
    final greeting = wish.isEmpty ? _hello(bd.hour) : wish;
    final official = today.m == 4 && today.d == 14;
    String clock(double t) => clubPanjika.tm(t).split(' ').last;
    return DayTheme(
      scene: scene,
      greeting: greeting,
      // 'শুভ শিবরাত্রি'র নিচে আবার 'শিবরাত্রি' নয়
      occasion: occasion.isEmpty || greeting.contains(occasion.split(' / ').first) ? '' : occasion.split(' (').first.split(' / ').first.replaceFirst(' — ', ': '),
      date: official ? 'পয়লা বৈশাখ, ১৪ এপ্রিল ${bnNum(bd.year)}' : '${weekDays[today.wd]}, ${bnNum(today.bd)} ${bMonths[today.bm]} ${bnNum(by)}',
      sunrise: clock(today.sr),
      sunset: clock(today.ss),
      sun: (side: sun.side, alt: sun.alt),
      morning: sun.morning,
      moonUp: _moonAt(bd, jd),
      moonAge: Panjika.tithiF(jd),
    );
  }

  static String _hello(int h) => h < 4 || h >= 20 ? 'শুভ রাত্রি' : h < 12 ? 'শুভ সকাল' : h < 15 ? 'শুভ দুপুর' : h < 18 ? 'শুভ বিকাল' : 'শুভ সন্ধ্যা';

  static (Scene, String, String)? _occasion(PDay x, PDay before) {
    (Scene, String, String)? pick(PDay d, String part, Scene s, String greeting) => d.has(part) ? (s, greeting, d.ev.firstWhere((e) => e.name.contains(part)).name) : null;
    // চাঁদ দেখায় এক দিন এদিক-ওদিক হয়, তাই ঈদের পরের দিনও ঈদের দৃশ্য
    for (final d in [x, before]) {
      final eid = pick(d, 'ঈদুল', Scene.eid, 'ঈদ মোবারক');
      if (eid != null) return eid;
    }
    // বাংলাদেশে নববর্ষ সরকারিভাবে ১৪ এপ্রিল, পঞ্জিকামতে সাধারণত পরদিন: দুই দিনই
    if (x.m == 4 && x.d == 14) return (Scene.boishakh, 'শুভ নববর্ষ', '');
    // তিথি দুই দিন চললে মাঝের দিনটিও দুর্গাপূজার
    if (before.has('দুর্গাপূজা') && !x.has('দশমী') && !x.has('দুর্গাপূজা')) return (Scene.durga, 'শারদীয় শুভেচ্ছা', 'দুর্গাপূজা');
    if (x.m == 2 && x.d == 14 && !x.has('সরস্বতী')) return (Scene.spring, 'শুভ পহেলা ফাল্গুন', 'বসন্ত বরণ');
    for (final (part, scene, greeting) in _days) {
      final hit = pick(x, part, scene, greeting);
      if (hit != null) return hit;
    }
    return _puja(x) ?? _small(x);
  }

  /// যে দিনে একাধিক উপলক্ষ, সেদিন তালিকার আগেরটির দৃশ্য। শুভেচ্ছা ফাঁকা হলে 'শুভ <উপলক্ষ>'।
  static const _days = [
    ('পয়লা বৈশাখ', Scene.boishakh, 'শুভ নববর্ষ'),
    ('শহীদ দিবস', Scene.shaheed, 'শহীদদের প্রতি বিনম্র শ্রদ্ধা'),
    ('স্বাধীনতা', Scene.flag, 'মহান স্বাধীনতা দিবস'),
    ('বিজয় দিবস', Scene.flag, 'মহান বিজয় দিবস'),
    ('গণহত্যা', Scene.candles, 'শহীদদের প্রতি বিনম্র শ্রদ্ধা'),
    ('বুদ্ধিজীবী', Scene.candles, 'শহীদদের প্রতি বিনম্র শ্রদ্ধা'),
    ('মহালয়া', Scene.durga, 'শুভ মহালয়া'),
    ('বাসন্তী বিজয়া', Scene.durga, 'শুভ বাসন্তী বিজয়া'),
    ('বিজয়া দশমী', Scene.durga, 'শুভ বিজয়া'),
    ('দুর্গাপূজা', Scene.durga, 'শারদীয় শুভেচ্ছা'),
    ('বাসন্তী', Scene.durga, 'শুভ বাসন্তী পূজা'),
    ('জগদ্ধাত্রী', Scene.durga, 'শুভ জগদ্ধাত্রী পূজা'),
    ('দীপাবলি', Scene.diwali, 'শুভ দীপাবলি'),
    ('কালীপূজা', Scene.kali, 'শুভ কালীপূজা'),
    ('সরস্বতী', Scene.saraswati, 'শুভ সরস্বতী পূজা'),
    ('দোলযাত্রা', Scene.dol, 'শুভ দোলযাত্রা'),
    ('কোজাগরী', Scene.lakshmi, 'শুভ লক্ষ্মীপূজা'),
    ('রথযাত্রা', Scene.rath, 'শুভ রথযাত্রা'),
    ('উল্টোরথ', Scene.rath, 'শুভ উল্টোরথ'),
    ('মহাশিবরাত্রি', Scene.shiva, 'শুভ মহাশিবরাত্রি'),
    ('জন্মাষ্টমী', Scene.krishna, 'শুভ জন্মাষ্টমী'),
    ('নন্দোৎসব', Scene.krishna, 'শুভ নন্দোৎসব'),
    ('রাধাষ্টমী', Scene.krishna, 'শুভ রাধাষ্টমী'),
    ('ঝুলন', Scene.krishna, 'শুভ ঝুলন ও রাখীবন্ধন'),
    ('রাস পূর্ণিমা', Scene.krishna, 'শুভ রাস পূর্ণিমা'),
    ('গণেশ', Scene.ganesh, 'শুভ গণেশ চতুর্থী'),
    ('বিশ্বকর্মা', Scene.kites, 'শুভ বিশ্বকর্মা পূজা'),
    ('মনসা', Scene.manasa, 'শুভ মনসা পূজা'),
    ('ছট পূজা', Scene.ganga, 'শুভ ছট পূজা'),
    ('গঙ্গা', Scene.ganga, 'শুভ গঙ্গাপূজা'),
    ('স্নানযাত্রা', Scene.ganga, 'শুভ স্নানযাত্রা'),
    ('রামনবমী', Scene.ram, 'শুভ রামনবমী'),
    ('সীতা নবমী', Scene.ram, 'শুভ সীতা নবমী'),
    ('হনুমান', Scene.hanuman, 'শুভ হনুমান জয়ন্তী'),
    ('অক্ষয় তৃতীয়া', Scene.vishnu, 'শুভ অক্ষয় তৃতীয়া'),
    ('নৃসিংহ', Scene.vishnu, 'শুভ নৃসিংহ চতুর্দশী'),
    ('বামন', Scene.vishnu, 'শুভ বামন দ্বাদশী'),
    ('অনন্ত', Scene.vishnu, 'শুভ অনন্ত চতুর্দশী'),
    ('পৌষ সংক্রান্তি', Scene.harvest, 'শুভ পৌষ পার্বণ'),
    ('নবান্ন', Scene.harvest, 'শুভ নবান্ন'),
    ('ভাইফোঁটা', Scene.mangal, 'শুভ ভাইফোঁটা'),
    ('জামাইষষ্ঠী', Scene.mangal, 'শুভ জামাইষষ্ঠী'),
    ('বুদ্ধ পূর্ণিমা', Scene.purnima, 'শুভ বুদ্ধ পূর্ণিমা'),
    ('গুরু পূর্ণিমা', Scene.purnima, 'শুভ গুরু পূর্ণিমা'),
    ('মাঘী পূর্ণিমা', Scene.purnima, 'শুভ মাঘী পূর্ণিমা'),
    ('পৌষ পূর্ণিমা', Scene.purnima, 'শুভ পৌষ পূর্ণিমা'),
    ('মে দিবস', Scene.may, 'মহান মে দিবস'),
    ('ইংরেজি নববর্ষ', Scene.newYear, 'শুভ ইংরেজি নববর্ষ'),
    ('বড়দিন', Scene.christmas, 'শুভ বড়দিন'),
    ('রমজান শুরু', Scene.eid, 'রমজান মোবারক'),
    ('মিলাদুন্নবী', Scene.eid, 'পবিত্র ঈদে মিলাদুন্নবী'),
    ('শবে', Scene.eid, 'পবিত্র রজনীর শুভেচ্ছা'),
    ('হিজরি নববর্ষ', Scene.eid, 'শুভ হিজরি নববর্ষ'),
  ];

  /// একাদশী, দিবস বা সংক্রান্তির মতো ছোট উপলক্ষ: আকাশই থাকে, নামটি নিচে দেখায়
  static (Scene, String, String)? _small(PDay x) {
    for (final kind in const ['divas', 'muslim', 'ekadashi', 'special']) {
      final e = x.ev.where((e) => e.kind == kind).firstOrNull;
      if (e != null) return (Scene.sky, '', e.name);
    }
    return null;
  }

  static (Scene, String, String)? _puja(PDay x) {
    // ইতু পূজা অগ্রহায়ণের প্রতি রবিবার, তাই বাদ
    final e = x.ev.where((e) => e.kind == 'puja' && !e.name.startsWith('ইতু')).firstOrNull;
    if (e == null) return null;
    final name = e.name.split(RegExp(r' \(| / |, | — ')).first;
    return (Scene.puja, 'শুভ $name', e.name.split(' / ').first);
  }
}
