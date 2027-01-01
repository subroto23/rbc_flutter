// ওয়েবের পঞ্জিকার (panjika/astro.js ও data.js) হুবহু একই গণনা। ওয়েবের সাথে test/panjika_test.dart মেলায়।
import 'dart:math' as math;

import 'package:timezone/timezone.dart' as tz;

const _r = math.pi / 180;
const _day = 86400000;

double n360(double x) => x % 360;
double _s(double x) => math.sin(x * _r);
double _p(double x, int n) => math.pow(x, n).toDouble();

const bMonths = ['বৈশাখ','জ্যৈষ্ঠ','আষাঢ়','শ্রাবণ','ভাদ্র','আশ্বিন','কার্তিক','অগ্রহায়ণ','পৌষ','মাঘ','ফাল্গুন','চৈত্র'];
const ritu = ['গ্রীষ্ম','বর্ষা','শরৎ','হেমন্ত','শীত','বসন্ত'];
const lMonths = ['চৈত্র','বৈশাখ','জ্যৈষ্ঠ','আষাঢ়','শ্রাবণ','ভাদ্র','আশ্বিন','কার্তিক','অগ্রহায়ণ','পৌষ','মাঘ','ফাল্গুন'];
const weekDays = ['রবিবার','সোমবার','মঙ্গলবার','বুধবার','বৃহস্পতিবার','শুক্রবার','শনিবার'];
const gMonths = ['জানুয়ারি','ফেব্রুয়ারি','মার্চ','এপ্রিল','মে','জুন','জুলাই','আগস্ট','সেপ্টেম্বর','অক্টোবর','নভেম্বর','ডিসেম্বর'];
const _tithi = ['প্রতিপদ','দ্বিতীয়া','তৃতীয়া','চতুর্থী','পঞ্চমী','ষষ্ঠী','সপ্তমী','অষ্টমী','নবমী','দশমী','একাদশী','দ্বাদশী','ত্রয়োদশী','চতুর্দশী'];
const nakshatras = ['অশ্বিনী','ভরণী','কৃত্তিকা','রোহিণী','মৃগশিরা','আর্দ্রা','পুনর্বসু','পুষ্যা','অশ্লেষা','মঘা','পূর্বফাল্গুনী','উত্তরফাল্গুনী','হস্তা','চিত্রা','স্বাতী','বিশাখা','অনুরাধা','জ্যেষ্ঠা','মূলা','পূর্বাষাঢ়া','উত্তরাষাঢ়া','শ্রবণা','ধনিষ্ঠা','শতভিষা','পূর্বভাদ্রপদ','উত্তরভাদ্রপদ','রেবতী'];
const yogas = ['বিষ্কম্ভ','প্রীতি','আয়ুষ্মান','সৌভাগ্য','শোভন','অতিগণ্ড','সুকর্মা','ধৃতি','শূল','গণ্ড','বৃদ্ধি','ধ্রুব','ব্যাঘাত','হর্ষণ','বজ্র','সিদ্ধি','ব্যতীপাত','বরীয়ান','পরিঘ','শিব','সিদ্ধ','সাধ্য','শুভ','শুক্ল','ব্রহ্ম','ইন্দ্র','বৈধৃতি'];
const _kar7 = ['বব','বালব','কৌলব','তৈতিল','গর','বণিজ','বিষ্টি (ভদ্রা)'];
const rashis = ['মেষ','বৃষ','মিথুন','কর্কট','সিংহ','কন্যা','তুলা','বৃশ্চিক','ধনু','মকর','কুম্ভ','মীন'];
const _hijriMonths = ['মহররম','সফর','রবিউল আউয়াল','রবিউস সানি','জমাদিউল আউয়াল','জমাদিউস সানি','রজব','শাবান','রমজান','শাওয়াল','জিলকদ','জিলহজ'];

String tithiName(int i) => i == 14 ? 'পূর্ণিমা' : i == 29 ? 'অমাবস্যা' : _tithi[i % 15];
String paksha(int i) => i < 15 ? 'শুক্লপক্ষ' : 'কৃষ্ণপক্ষ';
String karName(int k) => switch (k) { 0 => 'কিংস্তুঘ্ন', 57 => 'শকুনি', 58 => 'চতুষ্পদ', 59 => 'নাগ', _ => _kar7[(k - 1) % 7] };
String bnNum(Object n) => '$n'.replaceAllMapped(RegExp(r'\d'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

/// [অমান্ত চান্দ্র মাস (০=চৈত্র), তিথি ০-২৯, নাম, ধরন, রাতের তিথি ধরে]
const _lunarFest = [
 (0, 5, 'বাসন্তী পূজা — ষষ্ঠী', 'puja', false),(0, 6, 'বাসন্তী সপ্তমী', 'puja', false),(0, 7, 'বাসন্তী অষ্টমী, অন্নপূর্ণা পূজা', 'puja', false),(0, 9, 'বাসন্তী বিজয়া দশমী', 'puja', false),
 (1, 6, 'গঙ্গা সপ্তমী', 'puja', false),(1, 8, 'সীতা নবমী', 'puja', false),(1, 13, 'নৃসিংহ চতুর্দশী', 'puja', false),
 (4, 4, 'নাগপঞ্চমী, মনসা পূজা', 'puja', false),(5, 7, 'রাধাষ্টমী', 'puja', false),(5, 11, 'বামন দ্বাদশী', 'puja', false),(5, 13, 'অনন্ত চতুর্দশী', 'puja', false),
 (9, 28, 'রটন্তী কালীপূজা', 'puja', false),(10, 5, 'শীতল ষষ্ঠী', 'special', false),(11, 14, 'গৌর পূর্ণিমা (শ্রীচৈতন্য আবির্ভাব)', 'puja', false),
 (0, 8, 'শ্রী রামনবমী', 'puja', false),(0, 14, 'হনুমান জয়ন্তী', 'puja', false),(1, 2, 'অক্ষয় তৃতীয়া', 'puja', false),(1, 14, 'বুদ্ধ পূর্ণিমা / ফলহারিণী নয়', 'puja', false),
 (2, 5, 'জামাইষষ্ঠী', 'special', false),(2, 9, 'দশহরা, গঙ্গাপূজা', 'puja', false),(2, 14, 'স্নানযাত্রা', 'puja', false),(2, 29, 'ফলহারিণী কালীপূজা', 'puja', false),
 (3, 1, 'রথযাত্রা', 'puja', false),(3, 9, 'উল্টোরথ', 'puja', false),(3, 14, 'গুরু পূর্ণিমা', 'puja', false),
 (4, 14, 'ঝুলন পূর্ণিমা, রাখীবন্ধন', 'puja', false),(4, 22, 'শ্রীকৃষ্ণ জন্মাষ্টমী', 'puja', false),(4, 23, 'নন্দোৎসব', 'puja', false),
 (5, 3, 'গণেশ চতুর্থী', 'puja', false),(5, 29, 'মহালয়া', 'special', false),
 (6, 5, 'দুর্গাপূজা — মহাষষ্ঠী', 'puja', false),(6, 6, 'দুর্গাপূজা — মহাসপ্তমী', 'puja', false),(6, 7, 'দুর্গাপূজা — মহাষ্টমী', 'puja', false),
 (6, 8, 'দুর্গাপূজা — মহানবমী', 'puja', false),(6, 9, 'বিজয়া দশমী', 'puja', false),(6, 14, 'কোজাগরী লক্ষ্মীপূজা', 'puja', true),
 (6, 28, 'ভূত চতুর্দশী', 'special', false),(6, 29, 'শ্যামা কালীপূজা, দীপাবলি', 'puja', true),(7, 1, 'ভাইফোঁটা', 'special', false),
 (7, 5, 'ছট পূজা', 'puja', false),(7, 8, 'জগদ্ধাত্রী পূজা', 'puja', false),(7, 14, 'রাস পূর্ণিমা', 'puja', false),
 (9, 14, 'পৌষ পূর্ণিমা', 'puja', false),(10, 4, 'সরস্বতী পূজা (বসন্ত পঞ্চমী)', 'puja', false),(10, 6, 'মাঘী সপ্তমী', 'puja', false),
 (10, 14, 'মাঘী পূর্ণিমা', 'puja', false),(10, 28, 'মহাশিবরাত্রি', 'puja', true),(11, 14, 'দোলযাত্রা (দোল পূর্ণিমা)', 'puja', false),(11, 20, 'শীতলাষ্টমী', 'puja', false),
];

/// [বাংলা মাস, দিন (০ = শেষ দিন), নাম, ধরন]
const _solarFest = [(0, 1, 'পয়লা বৈশাখ (নববর্ষ)', 'special'),(1, 11, 'জামাই (জ্যৈষ্ঠ)', 'none'),(4, 0, 'বিশ্বকর্মা পূজা', 'puja'),
 (5, 0, 'মহালক্ষ্মী / আশ্বিন সংক্রান্তি', 'none'),(6, 0, 'কার্তিক পূজা', 'puja'),(7, 1, 'নবান্ন', 'special'),(8, 0, 'পৌষ সংক্রান্তি (পৌষ পার্বণ, মকর সংক্রান্তি)', 'puja'),
 (11, 0, 'চৈত্র সংক্রান্তি (চড়ক, নীল পূজা)', 'puja'),(2, 7, 'অম্বুবাচী শুরু', 'special')];
const _ekS = ['কামদা','মোহিনী','নির্জলা','শয়ন','পবিত্রা','পার্শ্ব','পাশাঙ্কুশা','উত্থান','মোক্ষদা','পুত্রদা','ভৈমী','আমলকী'];
const _ekK = ['পাপমোচনী','বরূথিনী','অপরা','যোগিনী','কামিকা','অজা','ইন্দিরা','রমা','উৎপন্না','সফলা','ষটতিলা','বিজয়া'];
const _rikta = [3,8,13,18,23,28];
const _marriageNak = [3,4,9,11,12,14,16,18,20,25,26];
const _marriageMonth = [0,1,2,3,7,9,10];
const _badTithi = [3,7,8,13,14,29,18,22,23,28];
const _islam = {'1-1':'হিজরি নববর্ষ','1-10':'আশুরা','3-12':'ঈদে মিলাদুন্নবী (সা.)','7-26':'শবে মেরাজ (রাতে)','8-14':'শবে বরাত (রাতে)',
  '9-1':'রমজান শুরু (প্রথম রোজা)','9-26':'শবে কদর (রাতে)','10-1':'ঈদুল ফিতর','12-9':'আরাফাতের দিন','12-10':'ঈদুল আযহা'};
const _divas = {'1-1':'ইংরেজি নববর্ষ','2-21':'শহীদ দিবস ও আন্তর্জাতিক মাতৃভাষা দিবস','3-8':'আন্তর্জাতিক নারী দিবস','3-25':'গণহত্যা দিবস',
  '3-26':'স্বাধীনতা ও জাতীয় দিবস','4-7':'বিশ্ব স্বাস্থ্য দিবস','4-22':'ধরিত্রী দিবস','5-1':'মে দিবস','6-5':'বিশ্ব পরিবেশ দিবস',
  '9-8':'আন্তর্জাতিক সাক্ষরতা দিবস','10-5':'বিশ্ব শিক্ষক দিবস','11-4':'সংবিধান দিবস','12-10':'মানবাধিকার দিবস',
  '12-14':'শহীদ বুদ্ধিজীবী দিবস','12-16':'বিজয় দিবস','12-25':'বড়দিন'};
const lagnaQuality = {2:'উত্তম',5:'উত্তম',6:'উত্তম',1:'মধ্যম',3:'মধ্যম',4:'মধ্যম',8:'মধ্যম',9:'মধ্যম',10:'মধ্যম',11:'মধ্যম'};

bool _uttarayan(PDay x) => const [9, 10, 11, 0, 1, 2].contains(x.sunR);
bool _notBad(PDay x) => !_rikta.contains(x.ti) && x.ti != 29;

/// শুভ কাজ: নাম, নক্ষত্র, বার, শর্ত
final goodWorks = <String, (String, List<int>, List<int>, bool Function(PDay))>{
  'diksha': ('দীক্ষা', [0,3,4,6,7,11,12,13,14,16,20,21,22,23,25,26], [1,3,4,5], (x) => _notBad(x)),
  'griharambha': ('গৃহারম্ভ', [3,4,7,11,12,13,14,16,20,21,22,23,25,26], [1,3,4,5,6], (x) => [0,3,7,9,10].contains(x.bm) && _notBad(x) && x.ti!=14),
  'devarambha': ('দেবগৃহারম্ভ', [3,4,7,11,12,13,16,20,21,25,26], [1,3,4,5], (x) => x.ti<14 && _uttarayan(x) && _notBad(x)),
  'devapravesh': ('দেবগৃহপ্রবেশ', [3,4,11,13,16,20,21,25,26], [1,3,4,5], (x) => x.ti<14 && _uttarayan(x) && _notBad(x)),
  'bhumi': ('ভূমি ক্রয়-বিক্রয়', [3,4,6,7,11,12,13,16,20,21,25,26], [1,3,4,5], (x) => _notBad(x) && x.ti!=7 && x.ti!=22),
  'haridra': ('গাত্রহরিদ্রা', [3,4,9,11,12,14,16,18,20,25,26], [0,1,3,4,5], (x) => _marriageMonth.contains(x.bm) && _notBad(x)),
  'garbha': ('গর্ভাধান', [3,4,7,11,12,14,16,20,21,22,23,25], [1,3,4,5], (x) => _notBad(x) && ![7,22,14].contains(x.ti)),
  'panchamrita': ('পঞ্চামৃত', [0,3,4,6,7,11,12,13,14,16,20,21,25,26], [1,3,4,5], (x) => _notBad(x) && x.ti<14),
  'sadh': ('সাধভক্ষণ', [0,3,4,6,7,11,12,13,14,16,20,21,25,26], [1,3,4,5], (x) => _notBad(x) && x.ti<14),
  'vishnu': ('বিষ্ণুপ্রতিষ্ঠা', [3,4,6,7,11,12,13,16,20,21,25,26], [1,3,4,5], (x) => x.ti<14 && _uttarayan(x) && _notBad(x)),
  'shiva': ('শিবপ্রতিষ্ঠা', [3,4,6,7,11,12,13,16,20,21,25,26], [1,3,4,5], (x) => _uttarayan(x) && _notBad(x)),
  'vriksha': ('বৃক্ষপ্রতিষ্ঠা', [3,4,7,11,12,13,16,20,21,25,26], [0,1,3,4,5], (x) => _notBad(x)),
  'shanti': ('শান্তিস্বস্ত্যয়নাদি', [0,3,4,7,11,12,13,14,16,20,21,22,25,26], [1,3,4,5], (x) => _notBad(x)),
  'graha': ('গ্রহপূজা', [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26], [0,1,2,3,4,5,6], (x) => _notBad(x)),
  'anna': ('অন্নপ্রাশন', [0,3,4,6,7,11,12,13,14,16,20,21,22,23,25,26], [1,3,4,5], (x) => !_rikta.contains(x.ti) && ![7,22,14,29].contains(x.ti)),
  'griha': ('গৃহপ্রবেশ', [3,4,11,13,16,20,21,25,26], [1,3,4,5,6], (x) => [9,10,0,1].contains(x.bm) && !_rikta.contains(x.ti) && x.ti!=29 && x.ti!=14),
  'upa': ('উপনয়ন', [0,6,7,12,13,14,21,22,23,26], [1,3,4,5], (x) => [9,10,11,0].contains(x.bm) && [1,2,4,9,10,11].contains(x.ti)),
};

const _planets = {
 'merc': [0.38709927,0,0.20563593,0.00001906,7.00497902,252.2503235,149472.67411175,77.45779628,0.16047689,48.33076593,-0.12534081],
 'venus': [0.72333566,0,0.00677672,-0.00004107,3.39467605,181.9790995,58517.81538729,131.60246718,0.00268329,76.67984255,-0.27769418],
 'earth': [1.00000261,0,0.01671123,-0.00004392,-0.00001531,100.46457166,35999.37244981,102.93768193,0.32327364,0,0],
 'mars': [1.52371034,0,0.0933941,0.00007882,1.84969142,-4.55343205,19140.30268499,-23.94362959,0.44441088,49.55953891,-0.29257343],
 'jup': [5.202887,0,0.04838624,-0.00013253,1.30439695,34.39644051,3034.74612775,14.72847983,0.21252668,100.47390909,0.20469106],
 'sat': [9.53667594,0,0.05386179,-0.00050991,2.48599187,49.95424423,1222.49362201,92.59887831,-0.41897216,113.66242448,-0.28867794]};

/// উম্মুল কুরা: ১৩০০ থেকে ১৬০০ হিজরির প্রতি মাসের দৈর্ঘ্য (বছরে তিন ঘর; ৩০ দিন হলে ১)
const _umalqura =
    '5552ab9372b657636cb55aaa95649e95d2ba5b53aab4ba9652e2ad56db5a752f25e8ad16a56ab56b4da9b92b2564ba9b35a6d95d4da5d4aa955369752f46e96d46a953525d4bd9ba3b4b69b2aa554ada5d2da6d9eaae94d2ac564aea6d56ad55d4aa9352ba5b53a6b5ea9d52d29a554ad56daea6e4ed1da2aaa95a2da5b9bb27646c95552ab4dbaba5b4da9d52aa592d26d8ed2daad5aa5a4b4979372b6975d69d52c9592b25b4db9d55d2da5d4aa9554daad3aabd2bc4b89a9552d5adb6a6d4dc9d92aa69562ae56d36ab55aaa94d49d95d2ba5b55aad55a9a92e26e55dada6d46a5b27a4d4ad56db5a754f49e92d26a563566b5baab92b2568ba9b55aada5b4da9b52a9a536276575af26d46a95552ad4bd9ba574b69b52a9552da5d4daad96b2e95e2ac9692eaad56ad65d4ad1562bc5b53a6b5db2d64d29a554ad96daea6e8ed1da4d4aa6a2da5b9b72b686d16554ab95b2ba5b5da9d52ca694e46e95d4daad5aaaa4d49b9374b6975d6ad52aa594b2ab55bad95d2dc5d92b25555ab55b4ba97a2745593aab4d69d65d2ba5b4aa954ad15d2dd9da5b45a952d25b8b717656db6aacaa9652b15b2bb5b6daab94d46a8d52da9d55a755749f13e4aa965566b5baab94';
const _umalquraStart = -31826, _umalquraEnd = 74839;

class PEvent {
  const PEvent(this.name, this.kind, [this.sub = '']);

  final String name, kind, sub;
}

typedef Lagna = ({int rashi, double from, double to, String quality, int nak, bool night});
typedef Clock = ({int y, int mo, int d, int h, int m});

class PDay {
  PDay({required this.y, required this.m, required this.d, required this.wd, required this.bm, required this.bd, required this.sr, required this.srN, required this.ss, required this.aru, required this.ti, required this.present, required this.nak, required this.yoga, required this.kar, required this.moonR, required this.sunR, required this.lm, required this.night, required this.adhik});

  /// ইংরেজি তারিখ, বার (০ = রবি), বাংলা মাস ও দিন
  final int y, m, d, wd, bm, bd;

  /// সূর্যোদয়, পরদিনের সূর্যোদয়, সূর্যাস্ত, রাত (জুলিয়ান দিন)
  final double sr, srN, ss, night;
  final int aru, ti, nak, yoga, kar, moonR, sunR, lm;
  final List<int> present;
  final bool adhik;

  List<PEvent> ev = [];
  List<Lagna> lagnas = const [];
  final Set<String> good = {};
  bool last = false, panchak = false, nishi = false, shrFirst = false, pitri = false;
  int? smEk, gEk;
  int prevNight = -1, shr = 0;
  String mrita = '', hijri = '';
  (double, String)? grahan;

  int get key => y * 10000 + m * 100 + d;
  bool get marriage => lagnas.isNotEmpty;
  bool has(String part) => ev.any((e) => e.name.contains(part));
}

/// এক জায়গার ও এক সময়-অঞ্চলের পঞ্জিকা। [zone] ফাঁকা হলে বাংলাদেশ সময়।
class Panjika {
  Panjika({this.lat = 23.8103, this.lon = 90.4125, String zone = ''}) : zone = zone == 'Asia/Dhaka' ? '' : zone;

  final double lat, lon;
  final String zone;
  late final tz.Location? _place = zone.isEmpty ? null : tz.getLocation(zone);

  double offMs(double ms) => _place == null ? 216e5 : _place.timeZone((ms / 36e5).floor() * 3600000).offset.toDouble();

  Clock clock(double jd) {
    final ms = (jd - 2440587.5) * _day;
    final d = DateTime.fromMillisecondsSinceEpoch((ms + offMs(ms)).floor(), isUtc: true);
    return (y: d.year, mo: d.month, d: d.day, h: d.hour, m: d.minute);
  }

  String tm(double jd) {
    final t = clock(jd);
    final part = t.h < 4 ? 'রাত' : t.h < 6 ? 'ভোর' : t.h < 12 ? 'সকাল' : t.h < 16 ? 'দুপুর' : t.h < 18 ? 'বিকাল' : t.h < 20 ? 'সন্ধ্যা' : 'রাত';
    return '$part ${bnNum(t.h % 12 == 0 ? 12 : t.h % 12)}:${bnNum('${t.m}'.padLeft(2, '0'))}';
  }

  // ---------- আকাশের হিসাব ----------
  static double _dT(double jd) {
    final y = 2000 + (jd - 2451545) / 365.25;
    double t, u, s;
    if (y < -500) {
      u = (y - 1820) / 100;
      s = -20 + 32 * u * u;
    } else if (y < 500) {
      u = y / 100;
      s = 10583.6 - 1014.41 * u + 33.78311 * _p(u, 2) - 5.952053 * _p(u, 3) - 0.1798452 * _p(u, 4) + 0.022174192 * _p(u, 5) + 0.0090316521 * _p(u, 6);
    } else if (y < 1600) {
      u = (y - 1000) / 100;
      s = 1574.2 - 556.01 * u + 71.23472 * _p(u, 2) + 0.319781 * _p(u, 3) - 0.8503463 * _p(u, 4) - 0.005050998 * _p(u, 5) + 0.0083572073 * _p(u, 6);
    } else if (y < 1700) {
      t = y - 1600;
      s = 120 - 0.9808 * t - 0.01532 * _p(t, 2) + _p(t, 3) / 7129;
    } else if (y < 1800) {
      t = y - 1700;
      s = 8.83 + 0.1603 * t - 0.0059285 * _p(t, 2) + 0.00013336 * _p(t, 3) - _p(t, 4) / 1174000;
    } else if (y < 1860) {
      t = y - 1800;
      s = 13.72 - 0.332447 * t + 0.0068612 * _p(t, 2) + 0.0041116 * _p(t, 3) - 0.00037436 * _p(t, 4) + 0.0000121272 * _p(t, 5) - 0.0000001699 * _p(t, 6) + 0.000000000875 * _p(t, 7);
    } else if (y < 1900) {
      t = y - 1860;
      s = 7.62 + 0.5737 * t - 0.251754 * _p(t, 2) + 0.01680668 * _p(t, 3) - 0.0004473624 * _p(t, 4) + _p(t, 5) / 233174;
    } else if (y < 1920) {
      t = y - 1900;
      s = -2.79 + 1.494119 * t - 0.0598939 * _p(t, 2) + 0.0061966 * _p(t, 3) - 0.000197 * _p(t, 4);
    } else if (y < 1941) {
      t = y - 1920;
      s = 21.20 + 0.84493 * t - 0.0761 * _p(t, 2) + 0.0020936 * _p(t, 3);
    } else if (y < 1961) {
      t = y - 1950;
      s = 29.07 + 0.407 * t - t * t / 233 + _p(t, 3) / 2547;
    } else if (y < 1986) {
      t = y - 1975;
      s = 45.45 + 1.067 * t - t * t / 260 - _p(t, 3) / 718;
    } else if (y < 2005) {
      t = y - 2000;
      s = 63.86 + 0.3345 * t - 0.060374 * _p(t, 2) + 0.0017275 * _p(t, 3) + 0.000651814 * _p(t, 4) + 0.00002373599 * _p(t, 5);
    } else if (y < 2050) {
      t = y - 2000;
      s = 62.92 + 0.32217 * t + 0.005589 * t * t;
    } else if (y < 2150) {
      u = (y - 1820) / 100;
      s = -20 + 32 * u * u - 0.5628 * (2150 - y);
    } else {
      u = (y - 1820) / 100;
      s = -20 + 32 * u * u;
    }
    return s / 86400;
  }

  static double _cent(double jd) => (jd + _dT(jd) - 2451545) / 36525;

  static double _sunTrop(double jd) {
    final t = _cent(jd), l0 = 280.46646 + 36000.76983 * t, m = 357.52911 + 35999.05029 * t;
    final c = (1.914602 - 0.004817 * t) * _s(m) + 0.019993 * _s(2 * m) + 0.000289 * _s(3 * m);
    return n360(l0 + c - 0.00569 - 0.00478 * _s(125.04 - 1934.136 * t));
  }

  static double _moonTrop(double jd) {
    final t = _cent(jd), l = 218.3164477 + 481267.88123421 * t, d = 297.8501921 + 445267.1114034 * t;
    final m = 357.5291092 + 35999.0502909 * t, mp = 134.9633964 + 477198.8675055 * t, f = 93.272095 + 483202.0175233 * t, e = 1 - 0.002516 * t;
    final s = 6288774 * _s(mp) + 1274027 * _s(2 * d - mp) + 658314 * _s(2 * d) + 213618 * _s(2 * mp) - 185116 * e * _s(m) - 114332 * _s(2 * f) +
        58793 * _s(2 * d - 2 * mp) + 57066 * e * _s(2 * d - m - mp) + 53322 * _s(2 * d + mp) + 45758 * e * _s(2 * d - m) - 40923 * e * _s(m - mp) -
        34720 * _s(d) - 30383 * e * _s(m + mp) + 15327 * _s(2 * d - 2 * f) - 12528 * _s(mp + 2 * f) + 10980 * _s(mp - 2 * f) + 10675 * _s(4 * d - mp) +
        10034 * _s(3 * mp) + 8548 * _s(4 * d - 2 * mp) - 7888 * e * _s(2 * d + m - mp) - 6766 * e * _s(2 * d + m) - 5163 * _s(d - mp) +
        4987 * e * _s(d + m) + 4036 * e * _s(2 * d - m + mp);
    return n360(l + s / 1e6 - 0.00478 * _s(125.04 - 1934.136 * t));
  }

  static double _ayan(double jd) => 23.853 + ((jd - 2451545) / 365.25) * 0.013969;
  static double _ahargana(double jd) => jd - 588465.5 + 75.77 / 360;
  // JS-এর % চিহ্ন রাখে
  static double _frac(double x) => x.remainder(1);

  /// সূর্যসিদ্ধান্তের স্ফুট সূর্য ও চন্দ্র (নিরয়ণ)
  static double sidSun(double jd) {
    final a = _ahargana(jd), mean = _frac(a * 4320000 / 1577917828) * 360;
    final apo = _frac(387 * (1955880000 + a / 365.258756) / 4.32e9) * 360;
    final m = (mean - apo) * _r, p = 14 - math.sin(m).abs() / 3;
    return n360(mean - math.asin(p / 360 * math.sin(m)) / _r);
  }

  static double sidMoon(double jd) {
    final a = _ahargana(jd), mean = _frac(a * 57753336 / 1577917828) * 360;
    final apo = _frac(a * 488203 / 1577917828 + 0.25) * 360;
    final m = (mean - apo) * _r, p = 32 - math.sin(m).abs() / 3;
    return n360(mean - math.asin(p / 360 * math.sin(m)) / _r);
  }

  static double _elong(double jd) => n360(sidMoon(jd) - sidSun(jd));
  static double _elongM(double jd) => n360(_moonTrop(jd) - _sunTrop(jd));
  static double tithiF(double jd) => _elong(jd) / 12;
  static double nakF(double jd) => sidMoon(jd) / (360 / 27);
  static double yogaF(double jd) => n360(sidSun(jd) + sidMoon(jd)) / (360 / 27);
  static double karF(double jd) => _elong(jd) / 6;

  int _bSunRashi(double jd) => (sidSun(jd + (offMs((jd - 2440587.5) * _day) - 198e5) / _day) / 30).floor();

  /// স্থানীয় মধ্যরাত
  double jd0(int y, int m, int d) {
    final u = DateTime.utc(y, m, d).millisecondsSinceEpoch.toDouble();
    return (u - offMs(u - offMs(u))) / _day + 2440587.5;
  }

  double sun(int y, int m, int d, {bool set = false}) {
    final n = (DateTime.utc(y, m, d).millisecondsSinceEpoch / _day + 2440588 - 2451545).round(), js = n - lon / 360;
    final a = n360(357.5291 + 0.98560028 * js), c = 1.9148 * _s(a) + 0.02 * _s(2 * a) + 0.0003 * _s(3 * a), lam = n360(a + c + 282.9372);
    final jt = 2451545 + js + 0.0053 * _s(a) - 0.0069 * _s(2 * lam), dec = math.asin(_s(lam) * _s(23.44));
    final w = math.acos((_s(-0.833) - _s(lat) * math.sin(dec)) / (math.cos(lat * _r) * math.cos(dec))) / _r;
    return set ? jt + w / 360 : jt - w / 360;
  }

  double? moon(int y, int m, int d, {bool set = false}) {
    double alt(double jd) {
      const eps = 23.439;
      final lam = _moonTrop(jd), ra = math.atan2(_s(lam) * math.cos(eps * _r), math.cos(lam * _r)), de = math.asin(_s(eps) * _s(lam));
      final h = (n360(280.46061837 + 360.98564736629 * (jd - 2451545)) + lon) * _r - ra;
      return math.asin(_s(lat) * math.sin(de) + math.cos(lat * _r) * math.cos(de) * math.cos(h)) / _r - 0.125;
    }

    final a = jd0(y, m, d);
    var p = alt(a);
    for (var t = a + 1 / 96; t <= a + 1; t += 1 / 96) {
      final q = alt(t);
      if (!set && p < 0 && q >= 0 || set && p >= 0 && q < 0) {
        var lo = t - 1 / 96, hi = t;
        for (var i = 0; i < 20; i++) {
          final mid = (lo + hi) / 2;
          (alt(mid) < 0) != set ? lo = mid : hi = mid;
        }
        return hi;
      }
      p = q;
    }
    return null;
  }

  static double nextChange(double Function(double) f, double jd, int mod) {
    final i = f(jd).floor() % mod;
    var t = jd;
    while (f(t).floor() % mod == i) {
      t += 1 / 48;
    }
    var lo = t - 1 / 48, hi = t;
    for (var k = 0; k < 25; k++) {
      final mid = (lo + hi) / 2;
      f(mid).floor() % mod == i ? lo = mid : hi = mid;
    }
    return hi;
  }

  static double prevChange(double Function(double) f, double jd, int mod) {
    final cur = f(jd).floor() % mod;
    var t = jd;
    while (f(t).floor() % mod == cur && jd - t < 2) {
      t -= 1 / 48;
    }
    var lo = t, hi = t + 1 / 48;
    for (var k = 0; k < 25; k++) {
      final mid = (lo + hi) / 2;
      f(mid).floor() % mod == cur ? hi = mid : lo = mid;
    }
    return hi;
  }

  static List<double> _wraps(double a, double b, double Function(double) f) {
    final out = <double>[];
    var p = f(a);
    for (var t = a + 0.5; t <= b; t += 0.5) {
      final q = f(t);
      if (q < p) {
        var lo = t - 0.5, hi = t;
        for (var k = 0; k < 30; k++) {
          final mid = (lo + hi) / 2;
          f(mid) > 180 ? lo = mid : hi = mid;
        }
        out.add(hi);
      }
      p = q;
    }
    return out;
  }

  double ascendant(double jd) {
    final eps = 23.4393 - 0.013 * _cent(jd), th = n360(280.46061837 + 360.98564736629 * (jd - 2451545) + lon);
    final a = math.atan2(math.cos(th * _r), -(math.sin(th * _r) * math.cos(eps * _r) + math.tan(lat * _r) * math.sin(eps * _r))) / _r;
    return n360(a - _ayan(jd));
  }

  /// কোন সময়ে কোন লগ্ন
  List<(int, double, double)> lagnaSpans(double a, double b) {
    final out = <(int, double, double)>[];
    var r = (ascendant(a) / 30).floor(), s = a;
    for (var t = a + 1 / 288; t <= b + 1e-9; t += 1 / 288) {
      final q = (ascendant(math.min(t, b)) / 30).floor();
      if (q != r) {
        var lo = t - 1 / 288, hi = t;
        for (var k = 0; k < 20; k++) {
          final mid = (lo + hi) / 2;
          (ascendant(mid) / 30).floor() == r ? lo = mid : hi = mid;
        }
        out.add((r, s, hi));
        r = q;
        s = hi;
      }
    }
    out.add((r, s, b));
    return out;
  }

  static double _moonLat(double jd) {
    final t = _cent(jd), d = 297.8501921 + 445267.1114034 * t, mp = 134.9633964 + 477198.8675055 * t, f = 93.272095 + 483202.0175233 * t;
    return 5.128122 * _s(f) + 0.280602 * _s(mp + f) + 0.277693 * _s(mp - f) + 0.173237 * _s(2 * d - f) + 0.055413 * _s(2 * d - mp + f) + 0.046271 * _s(2 * d - mp - f) + 0.032573 * _s(2 * d + f) + 0.017198 * _s(2 * mp + f);
  }

  static (double, double) _helio(String p, double t) {
    final v = _planets[p]!, a = v[0].toDouble(), e = v[2] + v[3] * t, l = v[5] + v[6] * t, wb = v[7] + v[8] * t, o = v[9] + v[10] * t;
    final m = n360(l - wb) * _r, w = (wb - o) * _r, om = o * _r, i = v[4] * _r;
    var ee = m;
    for (var k = 0; k < 8; k++) {
      ee = ee - (ee - e * math.sin(ee) - m) / (1 - e * math.cos(ee));
    }
    final xp = a * (math.cos(ee) - e), yp = a * math.sqrt(1 - e * e) * math.sin(ee);
    final cw = math.cos(w), sw = math.sin(w), co = math.cos(om), so = math.sin(om), ci = math.cos(i);
    return ((cw * co - sw * so * ci) * xp + (-sw * co - cw * so * ci) * yp, (cw * so + sw * co * ci) * xp + (-sw * so + cw * co * ci) * yp);
  }

  /// 'mars', 'merc', 'jup', 'venus', 'sat'-এর নিরয়ন অবস্থান
  static double planet(String p, double jd) {
    final t = _cent(jd), a = _helio(p, t), e = _helio('earth', t);
    return n360(math.atan2(a.$2 - e.$2, a.$1 - e.$1) / _r + 1.39697 * t - _ayan(jd));
  }

  static double rahu(double jd) => n360(125.04452 - 1934.136261 * _cent(jd) - _ayan(jd));

  List<Lagna> _marriage(PDay x) {
    bool ok(double t) {
      final ms = (t - 2440587.5) * _day;
      return _marriageNak.contains(nakF(t).floor()) && !_badTithi.contains(tithiF(t).floor()) && DateTime.fromMillisecondsSinceEpoch((ms + offMs(ms)).floor(), isUtc: true).weekday != DateTime.tuesday;
    }

    final spans = <(double, double)>[];
    double? st;
    for (var t = x.sr; t <= x.srN; t += 1 / 96) {
      final good = ok(t);
      if (good) st ??= t;
      if (!good && st != null) {
        spans.add((st, t));
        st = null;
      }
    }
    if (st != null) spans.add((st, x.srN));
    return [
      for (final (a, b) in spans)
        for (final (r, from, to) in lagnaSpans(a, b))
          if (lagnaQuality[r] != null && to - from >= 20 / 1440) (rashi: r, from: from, to: to, quality: lagnaQuality[r]!, nak: nakF((from + to) / 2).floor(), night: from >= x.ss),
    ];
  }

  // ---------- বছর ----------
  final _years = <int, List<PDay>>{};

  /// বঙ্গাব্দ [by]-এর সব দিন
  List<PDay> year(int by) => _years[by] ??= _build(by);

  List<PDay> _build(int by) {
    final gy = by + 593, days = <PDay>[];
    var start = DateTime.utc(gy, 4, 5);
    while (true) {
      final j = jd0(start.year, start.month, start.day);
      start = start.add(const Duration(days: 1));
      if (_bSunRashi(j) != 0 && _bSunRashi(j + 1) == 0) break;
    }
    final nms = _wraps(jd0(gy, 3, 1), jd0(gy + 1, 5, 30), _elong);
    final moons = [
      for (var i = 0; i < nms.length; i++)
        (nms[i], ((sidSun(nms[i]) / 30).floor() + 1) % 12, i + 1 < nms.length && (sidSun(nms[i]) / 30).floor() == (sidSun(nms[i + 1]) / 30).floor()),
    ];
    var bm = 0, bd = 0, prevT = -1;
    for (var d = start.subtract(const Duration(days: 1));; d = d.add(const Duration(days: 1))) {
      final js = jd0(d.year, d.month, d.day), sr = sun(d.year, d.month, d.day), nd = d.add(const Duration(days: 1)), srN = sun(nd.year, nd.month, nd.day);
      final ti = tithiF(sr).floor(), tiN = tithiF(srN).floor();
      if (d.isBefore(start)) {
        prevT = ti;
        continue;
      }
      if (days.isEmpty) {
        bm = 0;
        bd = 1;
      } else if (_bSunRashi(js) != _bSunRashi(js - 1)) {
        bm++;
        bd = 1;
      } else {
        bd++;
      }
      if (bm > 11) break;
      final lm = moons.where((n) => n.$1 <= sr).lastOrNull;
      final present = [if (ti != prevT) ti];
      if (tiN != ti) {
        for (var k = (ti + 1) % 30; k != tiN; k = (k + 1) % 30) {
          present.add(k);
        }
      }
      days.add(PDay(
        y: d.year, m: d.month, d: d.day, wd: d.weekday % 7, bm: bm, bd: bd, sr: sr, srN: srN, ss: sun(d.year, d.month, d.day, set: true),
        aru: tithiF(sr - 96 / 1440).floor(), ti: ti, present: present, nak: nakF(sr).floor(), yoga: yogaF(sr).floor(), kar: karF(sr).floor(),
        moonR: (sidMoon(sr) / 30).floor(), sunR: (sidSun(sr) / 30).floor(), lm: lm?.$2 ?? 0, night: js + 1, adhik: lm?.$3 ?? false,
      ));
      prevT = ti;
    }

    for (final (i, x) in days.indexed) {
      x.last = i + 1 == days.length || days[i + 1].bm != x.bm;
      // গোস্বামী মত: অরুণোদয়ে একাদশী থাকতে হবে; দশমীবিদ্ধা হলে পরদিন
      final pa = i > 0 ? days[i - 1].aru : -1, a = x.aru;
      if ((a == 10 || a == 25) && pa != a) {
        x.gEk = a;
      } else if ((a == 11 || a == 26) && pa == a - 2) {
        x.gEk = a - 1;
      }
      x.prevNight = i > 0 ? tithiF(days[i - 1].night).floor() : -1;
    }

    for (final (i, x) in days.indexed) {
      for (final t in x.present) {
        if (t == 10 || t == 25) x.smEk = t;
        if (t == 14) x.ev.add(const PEvent('পূর্ণিমা', 'purnima'));
        if (t == 29) x.ev.add(const PEvent('অমাবস্যা', 'amavasya'));
        if (!x.adhik) {
          for (final f in _lunarFest) {
            if (!f.$5 && f.$1 == x.lm && f.$2 == t) x.ev.add(PEvent(f.$3, f.$4));
          }
        }
      }
      final tNightRaw = tithiF(x.night).floor();
      if (!x.adhik) {
        for (final f in _lunarFest) {
          if (f.$5 && f.$1 == x.lm && tNightRaw == f.$2 && x.prevNight != f.$2) x.ev.add(PEvent(f.$3, f.$4));
        }
      }
      for (final f in _solarFest) {
        if (f.$4 != 'none' && f.$1 == x.bm && (f.$2 == 0 ? x.last : f.$2 == x.bd)) x.ev.add(PEvent(f.$3, f.$4));
      }
      if (x.smEk != null || x.gEk != null) {
        final t = x.smEk ?? x.gEk!;
        final mat = x.smEk != null && x.gEk != null ? '' : x.smEk != null ? ' (স্মার্ত মতে)' : ' (গোস্বামী মতে)';
        final name = x.adhik ? (t < 15 ? 'পদ্মিনী' : 'পরমা') : t < 15 ? _ekS[x.lm] : _ekK[(x.lm + 1) % 12];
        x.ev.insert(0, PEvent('$name একাদশী$mat', 'ekadashi', paksha(t)));
      }
      x.lagnas = _marriageMonth.contains(x.bm) && !x.adhik && !(x.bm == 2 && x.bd > 15) ? _marriage(x) : const [];
      if (x.marriage) x.ev.add(const PEvent('বিবাহের সম্ভাব্য দিন', 'marriage'));

      int at(double jd) => tithiF(jd).floor() % 30;
      final tSet = at(x.ss), tNight = tNightRaw % 30, tMoon = at(x.ss + 0.1), pv = i > 0 ? days[i - 1] : null;
      void vrat(String n) => x.ev.add(PEvent(n, 'vrat'));
      if (tNight == 28 && (pv == null || at(pv.night) != 28) && !x.has('শিবরাত্রি')) vrat('শিব চতুর্দশী (মাসিক শিবরাত্রি)');
      if ((tSet == 12 || tSet == 27) && (pv == null || at(pv.ss) != tSet)) vrat('প্রদোষ ব্রত');
      final pMoon = pv == null ? -1 : at(pv.ss + 0.1);
      if ((tMoon == 18 && pMoon != 18) || (tMoon == 19 && pMoon == 17)) vrat('সংকষ্টী চতুর্থী');
      if (x.present.contains(5) && !x.has('ষষ্ঠী')) vrat('ষষ্ঠী ব্রত');
      if (x.present.contains(7) && !x.has('অষ্টমী')) vrat('মাসিক দুর্গাষ্টমী');

      if (const [2, 7, 12].contains(x.ti % 15 + 1) && const [0, 2, 6].contains(x.wd)) {
        if (const [2, 6, 11, 15, 20, 24].contains(x.nak)) {
          x.mrita = 'ত্রিপাদ দোষ';
        } else if (const [4, 13, 22].contains(x.nak)) {
          x.mrita = 'দ্বিপাদ দোষ';
        }
      }
      x.panchak = x.moonR == 10 || x.moonR == 11;
      x.nishi = tNight == 14;
      x.shr = at(x.sr + (x.ss - x.sr) * 0.7);
      for (final MapEntry(:key, value: (_, nak, wd, ok)) in goodWorks.entries) {
        if (!x.adhik && nak.contains(x.nak) && wd.contains(x.wd) && ok(x)) x.good.add(key);
      }
    }

    // দুর্গাপূজা: মহাষ্টমী দুই সূর্যোদয়ে থাকলে পরের দিন; বিজয়া দশমী যেদিন অপরাহ্ণে দশমী
    final ai = days.lastIndexWhere((x) => x.lm == 6 && !x.adhik && x.ti == 7);
    if (ai >= 0) {
      const names = {'দুর্গাপূজা — মহাষ্টমী', 'দুর্গাপূজা — মহানবমী', 'বিজয়া দশমী'};
      for (var i = math.max(0, ai - 3); i < math.min(days.length, ai + 5); i++) {
        days[i].ev.removeWhere((e) => names.contains(e.name));
      }
      var di = -1;
      for (var i = ai; i < math.min(days.length, ai + 4) && di < 0; i++) {
        if (tithiF(days[i].sr + (days[i].ss - days[i].sr) * 0.6).floor() % 30 == 9) di = i;
      }
      if (di < 0) di = math.min(days.length - 1, ai + 2);
      days[ai].ev.add(const PEvent('দুর্গাপূজা — মহাষ্টমী', 'puja'));
      days[di == ai + 1 ? ai : ai + 1].ev.add(const PEvent('দুর্গাপূজা — মহানবমী', 'puja'));
      days[di].ev.add(const PEvent('বিজয়া দশমী', 'puja'));
    }

    for (final (i, x) in days.indexed) {
      if (x.last && !x.has('সংক্রান্তি')) x.ev.add(PEvent('${bMonths[x.bm]} সংক্রান্তি', 'special'));
      if (x.last && x.bm == 3) x.ev.add(const PEvent('মনসা পূজা', 'puja'));
      if (x.last && x.bm == 4) x.ev.add(const PEvent('অরন্ধন', 'special'));
      if (x.bm == 11 && i + 1 < days.length && days[i + 1].last) x.ev.add(const PEvent('নীল ষষ্ঠী', 'special'));
      if (x.bm == 7 && x.wd == 0) x.ev.add(const PEvent('ইতু পূজা', 'puja'));
      x.shrFirst = i == 0 || days[i - 1].shr != x.shr;
      x.pitri = x.lm == 5 && !x.adhik && x.ti >= 15 && x.ti < 29;
    }
    // বাংলাদেশে চাঁদ দেখা সাধারণত সৌদির এক দিন পরে
    for (final x in days) {
      final (hy, hm, hd) = _hijri(DateTime.utc(x.y, x.m, x.d).millisecondsSinceEpoch ~/ _day - 1);
      x.hijri = '${bnNum(hd)} ${_hijriMonths[hm - 1]} ${bnNum(hy)} হিজরি';
      final n = _islam['$hm-$hd'];
      if (n != null) x.ev.add(PEvent(n, 'muslim'));
    }
    for (final x in days) {
      final n = _divas['${x.m}-${x.d}'];
      if (n != null) x.ev.add(PEvent(n, 'divas'));
    }
    final a = days.first.sr - 1, b = days.last.srN + 1;
    void eclipse(double t, String n) {
      final c = clock(t);
      for (final x in days) {
        if (x.y == c.y && x.m == c.mo && x.d == c.d) {
          x.ev.add(PEvent(n, 'grahan'));
          x.grahan = (t, n);
        }
      }
    }

    for (final t in _wraps(a, b, _elongM)) {
      if (_moonLat(t).abs() < 1.5) eclipse(t, 'সূর্যগ্রহণ');
    }
    for (final t in _wraps(a, b, (jd) => n360(_elongM(jd) - 180))) {
      if (_moonLat(t).abs() < 1.0) eclipse(t, 'চন্দ্রগ্রহণ');
    }
    return days;
  }

  static (int, int, int) _hijri(int epochDay) {
    if (epochDay >= _umalquraStart && epochDay < _umalquraEnd) {
      var t = _umalquraStart;
      for (var i = 0; i < _umalqura.length; i += 3) {
        final mask = int.parse(_umalqura.substring(i, i + 3), radix: 16);
        for (var k = 0; k < 12; k++) {
          final n = 29 + (mask >> k & 1);
          if (epochDay < t + n) return (1300 + i ~/ 3, k + 1, epochDay - t + 1);
          t += n;
        }
      }
    }
    // টেবিলের বাইরে: গাণিতিক হিজরি (প্রতি ৩০ বছরে ১১টি অধিবর্ষ)
    final days = epochDay + 2440588 - 1948440;
    final year = ((30 * days + 10646) / 10631).floor();
    int first(int y, int m) => (29.5 * (m - 1)).ceil() + (y - 1) * 354 + ((3 + 11 * y) / 30).floor();
    final month = math.min(12, ((days - 29 - first(year, 1)) / 29.5).ceil() + 1);
    return (year, month, days - first(year, month) + 1);
  }
}
