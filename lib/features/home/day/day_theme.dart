import 'package:rbc_flutter_professional/features/panjika/engine.dart';

/// হোমের দৃশ্য: উৎসব থাকলে তার, না থাকলে ওই সময়ের আকাশ।
enum Scene { sky, eid, boishakh, newYear, flag, shaheed, christmas, durga, diwali, saraswati, dol, lakshmi, rath, puja }

/// ক্লাবের গ্রাম (কাদিরদী, বোয়ালমারী, ফরিদপুর): সূর্য ওঠা-ডোবার সময় এখানকার।
final clubPanjika = Panjika(lat: 23.3933, lon: 89.6861);

class DayTheme {
  const DayTheme({required this.scene, required this.greeting, required this.date, required this.occasion, required this.sunrise, required this.sunset, required this.sunAt, required this.moonAge});

  final Scene scene;

  /// 'ঈদ মোবারক', 'শুভ সকাল'…; [occasion] ফাঁকা হলে সাধারণ দিন
  final String greeting, date, occasion, sunrise, sunset;

  bool get festive => scene != Scene.sky;

  /// দিনে ০ (উদয়) থেকে ১ (অস্ত); রাতে ১ থেকে ২ (পরের উদয়)
  final double sunAt;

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

  static DayTheme of(DateTime now) {
    final bd = now.toUtc().add(const Duration(hours: 6));
    final (today, by) = _find(bd)!;
    final yesterday = _find(bd.subtract(const Duration(days: 1)))!.$1;
    final jd = now.toUtc().millisecondsSinceEpoch / 86400000 + 2440587.5;
    final double at;
    if (jd < today.sr) {
      at = 2 - (today.sr - jd) / (today.sr - yesterday.ss);
    } else if (jd <= today.ss) {
      at = (jd - today.sr) / (today.ss - today.sr);
    } else {
      at = 1 + (jd - today.ss) / (today.srN - today.ss);
    }
    final (scene, greeting, occasion) = _occasion(today, yesterday) ?? (Scene.sky, _hello(bd.hour), '');
    final official = today.m == 4 && today.d == 14;
    String clock(double t) => clubPanjika.tm(t).split(' ').last;
    return DayTheme(
      scene: scene,
      greeting: greeting,
      // 'শুভ শিবরাত্রি'র নিচে আবার 'শিবরাত্রি' নয়
      occasion: occasion.isEmpty || greeting.contains(occasion) ? '' : occasion.split(' (').first.replaceFirst(' — ', ': '),
      date: official ? 'পয়লা বৈশাখ, ১৪ এপ্রিল ${bnNum(bd.year)}' : '${weekDays[today.wd]}, ${bnNum(today.bd)} ${bMonths[today.bm]} ${bnNum(by)}',
      sunrise: clock(today.sr),
      sunset: clock(today.ss),
      sunAt: at,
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
    return pick(x, 'পয়লা বৈশাখ', Scene.boishakh, 'শুভ নববর্ষ') ??
        pick(x, 'শহীদ দিবস', Scene.shaheed, 'শহীদদের প্রতি বিনম্র শ্রদ্ধা') ??
        pick(x, 'স্বাধীনতা', Scene.flag, 'মহান স্বাধীনতা দিবস') ??
        pick(x, 'বিজয় দিবস', Scene.flag, 'মহান বিজয় দিবস') ??
        pick(x, 'মহালয়া', Scene.durga, 'শুভ মহালয়া') ??
        pick(x, 'বিজয়া দশমী', Scene.durga, 'শুভ বিজয়া') ??
        pick(x, 'দুর্গাপূজা', Scene.durga, 'শারদীয় শুভেচ্ছা') ??
        pick(x, 'দীপাবলি', Scene.diwali, 'শুভ দীপাবলি') ??
        pick(x, 'সরস্বতী', Scene.saraswati, 'শুভ সরস্বতী পূজা') ??
        pick(x, 'দোলযাত্রা', Scene.dol, 'শুভ দোলযাত্রা') ??
        pick(x, 'কোজাগরী', Scene.lakshmi, 'শুভ লক্ষ্মীপূজা') ??
        pick(x, 'রথযাত্রা', Scene.rath, 'শুভ রথযাত্রা') ??
        pick(x, 'উল্টোরথ', Scene.rath, 'শুভ উল্টোরথ') ??
        pick(x, 'ইংরেজি নববর্ষ', Scene.newYear, 'শুভ ইংরেজি নববর্ষ') ??
        pick(x, 'বড়দিন', Scene.christmas, 'শুভ বড়দিন') ??
        _puja(x);
  }

  static (Scene, String, String)? _puja(PDay x) {
    // ইতু পূজা অগ্রহায়ণের প্রতি রবিবার, তাই বাদ
    final e = x.ev.where((e) => e.kind == 'puja' && !e.name.startsWith('ইতু')).firstOrNull;
    if (e == null) return null;
    final name = e.name.split(RegExp(r' \(| / |, | — ')).first;
    return (Scene.puja, 'শুভ $name', e.name.split(' / ').first);
  }
}
