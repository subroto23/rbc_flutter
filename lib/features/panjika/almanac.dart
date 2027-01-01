import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/features/panjika/engine.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;

/// পঞ্জিকার অবস্থা ও সব লেখা: ওয়েবের public/panjika/app.js-এর হিসাবের অংশ। পর্দা এখান থেকে শুধু দেখায়।

typedef Ref = ({int by, int i});

class Place {
  const Place(this.name, this.lat, this.lon, [this.zone = '']);

  final String name, zone;
  final double lat, lon;
}

const dhaka = Place('ঢাকা', 23.8103, 90.4125);
const places = [
  dhaka, Place('চট্টগ্রাম', 22.3569, 91.7832), Place('খুলনা', 22.8456, 89.5403), Place('রাজশাহী', 24.3745, 88.6042), //
  Place('সিলেট', 24.8949, 91.8687), Place('বরিশাল', 22.701, 90.3535), Place('রংপুর', 25.7439, 89.2752), Place('ময়মনসিংহ', 24.7471, 90.4203),
  Place('কুমিল্লা', 23.4607, 91.1809), Place('যশোর', 23.1664, 89.2081), Place('দিনাজপুর', 25.6217, 88.6355), Place('কক্সবাজার', 21.4272, 92.0058),
  Place('কলকাতা', 22.5726, 88.3639, 'Asia/Kolkata'), Place('আগরতলা', 23.8315, 91.2868, 'Asia/Kolkata'), Place('গুয়াহাটি', 26.1445, 91.7362, 'Asia/Kolkata'),
  Place('দিল্লি', 28.6139, 77.209, 'Asia/Kolkata'), Place('কাঠমান্ডু', 27.7172, 85.324, 'Asia/Kathmandu'), Place('দুবাই', 25.2048, 55.2708, 'Asia/Dubai'),
  Place('রিয়াদ', 24.7136, 46.6753, 'Asia/Riyadh'), Place('কুয়ালালামপুর', 3.139, 101.6869, 'Asia/Kuala_Lumpur'), Place('সিঙ্গাপুর', 1.3521, 103.8198, 'Asia/Singapore'),
  Place('টোকিও', 35.6762, 139.6503, 'Asia/Tokyo'), Place('লন্ডন', 51.5074, -0.1278, 'Europe/London'), Place('প্যারিস', 48.8566, 2.3522, 'Europe/Paris'),
  Place('নিউ ইয়র্ক', 40.7128, -74.006, 'America/New_York'), Place('টরন্টো', 43.6532, -79.3832, 'America/Toronto'),
  Place('লস অ্যাঞ্জেলেস', 34.0522, -118.2437, 'America/Los_Angeles'), Place('সিডনি', -33.8688, 151.2093, 'Australia/Sydney'),
];

const gShortMonths = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রি', 'মে', 'জুন', 'জুলা', 'আগ', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
const ekTabs = [('goswami', 'গোস্বামী মতে'), ('smarta', 'স্মার্ত মতে'), ('nimbarka', 'নিম্বার্ক সম্প্রদায় মতে'), ('maha', 'মহাদ্বাদশী সহ'), ('all', 'সব মত')];
const ekNames = {'smarta': 'স্মার্ত', 'goswami': 'গোস্বামী', 'nimbarka': 'নিম্বার্ক', 'maha': 'মহাদ্বাদশী'};
const ekNotes = {
  'all': 'একই একাদশী বিভিন্ন মতে কোন দিনে, পাশাপাশি দেখুন। সব মত এক দিনে হলে একবারই দেখাবে।',
  'smarta': 'সূর্যোদয়ে একাদশী থাকলে সেদিন উপবাস। গৃহস্থ ও সাধারণ পঞ্জিকার প্রচলিত মত।',
  'goswami': 'বৈষ্ণব (হরিভক্তিবিলাস) মত: অরুণোদয়ে, অর্থাৎ সূর্যোদয়ের ৯৬ মিনিট আগে দশমী থাকলে সেই একাদশী দশমীবিদ্ধা, উপবাস পরদিন।',
  'nimbarka': 'নিম্বার্ক সম্প্রদায়ের নিয়ম: একাদশীর আগের রাতের অর্ধরাত্রে (সূর্যাস্ত ও সূর্যোদয়ের ঠিক মাঝামাঝি) দশমী থাকলে সেই একাদশী বিদ্ধা, উপবাস পরদিন।',
  'maha': 'গৌড়ীয় বৈষ্ণব ও ইসকনের নিয়ম: গোস্বামী মতের সাথে মহাদ্বাদশী। একাদশী দুই সূর্যোদয়ে থাকলে (উন্মীলনী), দ্বাদশী দুই সূর্যোদয়ে থাকলে (ব্যঞ্জুলী) বা পূর্ণিমা/অমাবস্যা দুই সূর্যোদয়ে থাকলে (পক্ষবর্ধিনী) উপবাস দ্বাদশীতে।',
};

String _hm(double d) {
  final m = (d * 1440).round();
  return '${bnNum(m ~/ 60)} ঘণ্টা ${bnNum(m % 60)} মিনিট';
}

String _danda(double d) {
  final p = (d * 3600).round();
  return '${bnNum(p ~/ 60)} দণ্ড ${bnNum(p % 60)} পল';
}

/// তালিকার এক সারি: বাঁয়ে [k] (পাশে ছোট [kSub]), ডানে [v], নিচে ছোট [sub]
class Kv {
  const Kv(this.k, this.v, {this.sub = '', this.kSub = '', this.tail = ''});

  final String k, v, sub, kSub, tail;
}

class Item {
  const Item(this.day, this.ref, this.kind, this.title, this.meta, this.extra);

  final PDay day;
  final Ref ref;
  final String kind, title, meta, extra;
}

class _Feed {
  const _Feed(this.has, this.kind, this.title, this.meta, [this.extra]);

  final bool Function(PDay x) has;
  final String Function(PDay x) kind, title, meta;
  final String Function(PDay x, Ref r)? extra;
}

String colorKind(String kind) => kind == 'vrat' || kind == 'grahan' ? 'special' : kind;

class Almanac extends ChangeNotifier {
  Almanac({DateTime Function()? now}) : _now = now ?? DateTime.now {
    tzdata.initializeTimeZones();
    _start();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      final t = todayDate();
      if (t != date) {
        _start();
        notifyListeners();
      }
    });
  }

  static const _store = FlutterSecureStorage();
  final DateTime Function() _now;
  late final Timer _timer;

  Place place = dhaka;
  String rule = 'udaya', ekMode = 'goswami', shubh = 'diksha';
  Panjika p = Panjika();
  final _years = <int, List<PDay>>{};
  final _ek = Expando<Map<String, ({String n, String why})>>();

  late (int, int, int) date;
  late Ref today;
  int get todayKey => date.$1 * 10000 + date.$2 * 100 + date.$3;
  int get minYear => today.by - 500;
  int get maxYear => today.by + 500;
  bool get abroad => p.zone.isNotEmpty;

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // ---------- সেটিংস ----------
  Future<void> load() async {
    try {
      final all = await _store.readAll();
      final at = (all['panjika_place'] ?? '').split('|');
      if (at.length == 4) place = Place(at[0], double.parse(at[1]), double.parse(at[2]), at[3]);
      rule = all['panjika_rule'] == 'start' ? 'start' : 'udaya';
      if (ekNotes.containsKey(all['panjika_ek'])) ekMode = all['panjika_ek']!;
      if (goodWorks.containsKey(all['panjika_shubh'])) shubh = all['panjika_shubh']!;
    } catch (e) {
      debugPrint('panjika settings: $e');
    }
    _reset();
  }

  void _save(String k, String v) => unawaited(_store.write(key: 'panjika_$k', value: v).catchError((Object e) => debugPrint('panjika settings: $e')));

  void _reset() {
    _years.clear();
    p = Panjika(lat: place.lat, lon: place.lon, zone: place.zone);
    _start();
    notifyListeners();
  }

  void setPlace(Place v) {
    place = v;
    _save('place', '${v.name}|${v.lat}|${v.lon}|${v.zone}');
    _reset();
  }

  void setRule(String v) {
    rule = v;
    _save('rule', v);
    _reset();
  }

  void setEk(String v) {
    ekMode = v;
    _save('ek', v);
    notifyListeners();
  }

  void setShubh(String v) {
    shubh = v;
    _save('shubh', v);
    notifyListeners();
  }

  void _start() {
    date = todayDate();
    today = find(date.$1, date.$2, date.$3)!;
  }

  // ---------- দিন ও বছর ----------
  (int, int, int) todayDate() {
    final ms = _now().millisecondsSinceEpoch, n = DateTime.fromMillisecondsSinceEpoch(ms + p.offMs(ms.toDouble()).round(), isUtc: true);
    return (n.year, n.month, n.day);
  }

  List<PDay> year(int by) => _years[by] ??= _ready(by);

  List<PDay> _ready(int by) {
    // ইঞ্জিনের বছর ভাগাভাগি হয়, তাই ঘটনার তালিকা বদলানোর আগে এই জায়গার নিজের [p]-ই ব্যবহার
    final ds = p.year(by);
    _annotate(ds);
    if (rule == 'start') _shift(ds);
    return ds;
  }

  void _put(PDay d, String k, String n, [String why = '']) => (_ek[d] ??= {})[k] = (n: n, why: why);
  Map<String, ({String n, String why})> ekOf(PDay x) => _ek[x] ?? const {};

  void _annotate(List<PDay> ds) {
    PDay? at(int i) => i >= 0 && i < ds.length ? ds[i] : null;
    for (var i = 0; i < ds.length; i++) {
      final x = ds[i];
      final n = x.ev.where((e) => e.kind == 'ekadashi').firstOrNull?.name.replaceAll(RegExp(r' \((স্মার্ত|গোস্বামী) মতে\)'), '') ?? 'একাদশী';
      if (x.smEk != null) {
        _put(x, 'smarta', n);
        final pv = at(i - 1), mid = pv != null ? (pv.ss + x.sr) / 2 : x.sr - .25;
        final vid = Panjika.tithiF(mid).floor() % 30 == x.smEk! - 1, tg = vid ? at(i + 1) : x;
        if (tg != null) _put(tg, 'nimbarka', n, vid ? 'অর্ধরাত্রে দশমীবিদ্ধা' : '');
      }
      if (x.gEk != null) {
        final e = x.gEk!, n1 = at(i + 1), n2 = at(i + 2);
        _put(x, 'goswami', n);
        var why = '';
        if (x.ti == e && n1?.ti == e) {
          why = 'উন্মীলনী';
        } else if (n1?.ti == e + 1 && n2?.ti == e + 1) {
          why = 'ব্যঞ্জুলী';
        } else {
          for (var k = i + 1; k < i + 8 && at(k + 1) != null; k++) {
            if (ds[k].ti == e + 4 && ds[k + 1].ti == e + 4) {
              why = 'পক্ষবর্ধিনী';
              break;
            }
          }
        }
        final tg = why.isEmpty ? x : n1;
        if (tg != null) _put(tg, 'maha', n, why);
      }
    }
  }

  void _shift(List<PDay> ds) {
    const move = {'purnima', 'amavasya', 'ekadashi'};
    final moved = <PEvent>{};
    for (var i = ds.length - 1; i > 0; i--) {
      final x = ds[i], mv = [for (final e in x.ev) if (move.contains(e.kind) && !moved.contains(e)) e];
      if (mv.isEmpty) continue;
      int ti(double t) => Panjika.tithiF(t).floor() % 30;
      var s = x.sr - 1.2;
      while (ti(s) == x.ti) {
        s -= .5;
      }
      var t = s;
      for (var k = 0; ti(t) != x.ti && k < 4; k++) {
        t = Panjika.nextChange(Panjika.tithiF, t, 30) + 1e-6;
      }
      var j = i;
      while (j > 0 && ds[j].sr > t) {
        j--;
      }
      if (j == i) continue;
      x.ev = [for (final e in x.ev) if (!mv.contains(e)) e];
      // const ঘটনা এক হলেও আলাদা ধরা দরকার, তাই নতুন করে বানানো
      final fresh = [for (final e in mv) PEvent(e.name, e.kind, e.sub)];
      moved.addAll(fresh);
      ds[j].ev = [...fresh, ...ds[j].ev];
    }
  }

  Ref ref(int by, int i) {
    while (i < 0) {
      by--;
      i += year(by).length;
    }
    while (i >= year(by).length) {
      i -= year(by).length;
      by++;
    }
    return (by: by, i: i);
  }

  Ref add(Ref r, int n) => ref(r.by, r.i + n);
  PDay day(Ref r) => year(r.by)[r.i];

  int yearOf(int y, int m, int d) {
    final by = m > 4 || (m == 4 && d >= 15) ? y - 593 : y - 594, k = y * 10000 + m * 100 + d, ys = year(by);
    return k < ys.first.key ? by - 1 : k > ys.last.key ? by + 1 : by;
  }

  Ref? find(int y, int m, int d) {
    final by = yearOf(y, m, d), i = year(by).indexWhere((x) => x.y == y && x.m == m && x.d == d);
    return i < 0 ? null : (by: by, i: i);
  }

  Ref? next(bool Function(PDay x) test, {Ref? from, int max = 420}) {
    var r = from ?? today;
    for (var n = 0; n < max; n++) {
      if (test(day(r))) return r;
      r = add(r, 1);
    }
    return null;
  }

  bool isToday(PDay x) => x.key == todayKey;
  bool isPast(PDay x) => x.key < todayKey;

  // ---------- লেখা ----------
  String g(PDay x) => '${bnNum(x.d)} ${gMonths[x.m - 1]} ${bnNum(x.y)}';
  String b(PDay x, int by) => '${bnNum(x.bd)} ${bMonths[x.bm]} ${bnNum(by)}';
  String gShort(PDay x) => '${bnNum(x.d)} ${gShortMonths[x.m - 1]} ${bnNum(x.y)}';
  String tm(double t) => p.tm(t);
  String tmOn(PDay x, double t) => '${p.clock(t).d != x.d ? 'পরদিন ' : ''}${p.tm(t)}';
  String span(double a, double b) => '${tm(a)} – ${tm(b)}';
  String clockOnly(double t) => tm(t).split(' ')[1];
  List<PEvent> events(PDay x) => [for (final e in x.ev) if (e.kind != 'marriage') e];

  String rel(PDay d) {
    final n = DateTime.utc(d.y, d.m, d.d).difference(DateTime.utc(date.$1, date.$2, date.$3)).inDays;
    return switch (n) { 0 => 'আজ', 1 => 'আগামীকাল', -1 => 'গতকাল', > 0 => '${bnNum(n)} দিন পর', _ => '${bnNum(-n)} দিন আগে' };
  }

  String get zoneLabel {
    final o = (p.offMs(_now().millisecondsSinceEpoch.toDouble()) / 60000).round(), a = o.abs();
    return '${place.name} সময় · UTC${o < 0 ? '−' : '+'}${bnNum(a ~/ 60)}${a % 60 > 0 ? ':${bnNum('${a % 60}'.padLeft(2, '0'))}' : ''}';
  }

  // ---------- পারণ ----------
  (PDay, double, double) _parana(PDay x, PDay y) {
    var t = x.sr - 1;
    for (var k = 0; k < 8; k++) {
      final e = Panjika.nextChange(Panjika.tithiF, t, 30);
      if (Panjika.tithiF(e + 1e-5).floor() % 15 == 11) break;
      t = e + 1e-5;
    }
    final from = Panjika.nextChange(Panjika.tithiF, t, 30), to = Panjika.nextChange(Panjika.tithiF, from + 1e-5, 30);
    final hv = from + (to - from) / 4, len = y.ss - y.sr, st = y.sr > hv ? y.sr : hv;
    var en = y.sr + len / 3;
    if (to > st && to < en) en = to;
    if (en <= st) en = st + len / 4;
    return (y, st, en);
  }

  List<(String, (PDay, double, double))> paranas(Ref r) {
    final x = day(r), y = day(add(r, 1));
    final who = [if (x.smEk != null) 'স্মার্ত', if (x.gEk != null) 'গোস্বামী'];
    if (who.isEmpty) return const [];
    final q = _parana(x, y);
    return who.length == 2 ? [('উভয় মত', q)] : [(who.first, q)];
  }

  String _pStr((PDay, double, double) q) {
    final a = tm(q.$2), z = tm(q.$3), part = '${a.split(' ')[0]} ';
    return '${bnNum(q.$1.d)} ${gShortMonths[q.$1.m - 1]}, $a – ${z.startsWith(part) ? z.substring(part.length) : z}';
  }

  String _paranaText(Ref r) => [for (final (m, q) in paranas(r)) 'পারণ${m == 'উভয় মত' ? '' : ' ($m)'}: ${_pStr(q)}'].join('\n');

  // ---------- একাদশী ----------
  List<String> _ekKeys(PDay x) => [for (final k in ekOf(x).keys) if (ekMode == 'all' || k == ekMode) k];

  String _ekExtra(PDay x, Ref r) {
    final y = day(add(r, 1));
    final ps = [for (final k in _ekKeys(x)) (k, ekOf(x)[k]!.why.isEmpty ? _parana(x, y) : (y, y.sr, y.sr + (y.ss - y.sr) / 3))];
    final same = ps.every((q) => q.$2.$2 == ps[0].$2.$2 && q.$2.$3 == ps[0].$2.$3);
    return same ? 'পারণ: ${_pStr(ps[0].$2)}' : [for (final (k, q) in ps) 'পারণ (${ekNames[k]}): ${_pStr(q)}'].join('\n');
  }

  // ---------- তালিকাগুলো ----------
  static const _festKinds = {'puja', 'special', 'grahan'};
  String _names(PDay x, Set<String> kinds) => [for (final e in x.ev) if (kinds.contains(e.kind)) e.name].join(', ');
  bool _any(PDay x, Set<String> kinds) => x.ev.any((e) => kinds.contains(e.kind));
  String _lm(PDay x) => '${lMonths[x.lm]} মাস';
  List<PDay> _monthOf(PDay x) => [for (final d in year(yearOf(x.y, x.m, x.d))) if (d.bm == x.bm) d];

  late final Map<String, _Feed> _feeds = {
    'puja': _Feed((x) => _any(x, _festKinds), (x) => colorKind(x.ev.firstWhere((e) => _festKinds.contains(e.kind)).kind), (x) => _names(x, _festKinds), (x) => tithiName(x.ti)),
    'ekadashi': _Feed((x) => _ekKeys(x).isNotEmpty, (_) => 'ekadashi', (x) {
      final m = ekOf(x)[_ekKeys(x).first]!;
      return '${m.n}${ekMode == 'maha' && m.why.isNotEmpty ? ' (${m.why} মহাদ্বাদশী)' : ''}';
    }, (x) {
      final ks = _ekKeys(x);
      final who = ekMode != 'all' ? '${ekNames[ekMode]} মতে' : ks.length == 4 ? 'সব মতে' : '${ks.map((k) => ekNames[k]).join(' ও ')} মতে';
      return '$who · ${_lm(x)}';
    }, _ekExtra),
    'moon': _Feed((x) => _any(x, {'purnima', 'amavasya'}), (x) => _any(x, {'purnima'}) ? 'purnima' : 'amavasya', (x) => _names(x, {'purnima', 'amavasya'}), _lm),
    'marriage': _Feed((x) => _any(x, {'marriage'}), (_) => 'marriage', (x) => '${bnNum(x.lagnas.length)}টি শুভ লগ্ন', (x) => nakshatras[x.nak],
        (x, _) => [for (final w in x.lagnas.take(2)) '${tmOn(x, w.from)} – ${tmOn(x, w.to)}, ${rashis[w.rashi]}'].join('\n') + (x.lagnas.length > 2 ? ' …' : '')),
    'vrat': _Feed((x) => _any(x, {'vrat'}), (_) => 'special', (x) => _names(x, {'vrat'}), (x) => '${tithiName(x.ti)}, ${_lm(x)}'),
    'months': _Feed((x) => x.bd == 1, (_) => 'puja', (x) => '${bMonths[x.bm]} মাস শুরু', (x) => '${bnNum(_monthOf(x).length)} দিনের মাস · ${ritu[x.bm ~/ 2]} ঋতু', (x, _) {
      final l = _monthOf(x).last;
      return 'সংক্রান্তি: ${gShort(l)}, ${weekDays[l.wd]}';
    }),
    'mrita': _Feed((x) => x.mrita.isNotEmpty, (_) => 'amavasya', (x) => '${x.mrita}${x.panchak ? ', পঞ্চক' : ''}', (x) => '${tithiName(x.ti)}, ${nakshatras[x.nak]}'),
    'nishi': _Feed((x) => x.nishi, (_) => 'purnima', (_) => 'পূর্ণিমা নিশি', (x) => '${_lm(x)} · পূর্ণিমা ${tmOn(x, Panjika.nextChange(Panjika.tithiF, x.sr, 30))} পর্যন্ত'),
    'shraddha': _Feed((x) => x.shrFirst, (_) => 'amavasya', (x) => '${tithiName(x.shr)} তিথির শ্রাদ্ধ${x.shr < 14 ? ' (শুক্ল)' : x.shr >= 15 && x.shr != 29 ? ' (কৃষ্ণ)' : ''}', (x) => x.pitri ? 'পিতৃপক্ষ' : _lm(x)),
    'muslim': _Feed((x) => _any(x, {'muslim'}), (_) => 'muslim', (x) => _names(x, {'muslim'}), (x) => x.hijri, (_, __) => 'চাঁদ দেখার উপর নির্ভর করে ১ দিন আগে-পরে হতে পারে'),
    'divas': _Feed((x) => _any(x, {'divas'}), (_) => 'divas', (x) => _names(x, {'divas'}), (x) => weekDays[x.wd]),
    'grahan': _Feed((x) => x.grahan != null, (_) => 'special', (x) => x.grahan!.$2, (x) => 'মধ্য সময় প্রায় ${tmOn(x, x.grahan!.$1)}', (_, __) => 'সব জায়গা থেকে দেখা নাও যেতে পারে'),
    'shubh': _Feed((x) => x.good.contains(shubh), (_) => 'marriage', (_) => '${goodWorks[shubh]!.$1}: শুভ দিন', (x) => '${tithiName(x.ti)}, ${paksha(x.ti)} · ${nakshatras[x.nak]}'),
    for (final (k, n) in const [('anna', 'অন্নপ্রাশনের'), ('griha', 'গৃহপ্রবেশের'), ('upa', 'উপনয়নের')])
      k: _Feed((x) => x.good.contains(k), (_) => 'marriage', (_) => '$n শুভ দিন', (x) => '${tithiName(x.ti)}, ${nakshatras[x.nak]}'),
  };

  bool isFeed(String k) => _feeds.containsKey(k);
  bool inFeed(String k, PDay x) => _feeds[k]!.has(x);

  Item item(String k, Ref r, {bool longDate = false}) {
    final f = _feeds[k]!, x = day(r);
    final when = longDate ? '${g(x)}, ${weekDays[x.wd]}' : '${gShort(x)}, ${weekDays[x.wd]} · ${f.meta(x)}';
    return Item(x, r, f.kind(x), f.title(x), when, f.extra?.call(x, r) ?? '');
  }

  String metaOf(String k, PDay x) => _feeds[k]!.meta(x);

  /// এক বছরের তালিকা, বাংলা মাস ধরে
  List<(PDay, List<Item>)> feedYear(String k, int by) {
    final out = <(PDay, List<Item>)>[], ds = year(by);
    for (var i = 0; i < ds.length; i++) {
      if (!inFeed(k, ds[i])) continue;
      if (out.isEmpty || out.last.$1.bm != ds[i].bm) out.add((ds[i], []));
      out.last.$2.add(item(k, (by: by, i: i)));
    }
    return out;
  }

  /// সামনের পূজা, একাদশী ও পূর্ণিমা/অমাবস্যা
  List<Item> get soon => [for (final k in ['puja', 'ekadashi', 'moon']) if (next((x) => inFeed(k, x)) case final r?) item(k, r, longDate: true)];

  // ---------- মাসের ক্যালেন্ডার ----------
  int cellTithi(Ref r) {
    final x = day(r);
    if (rule != 'start') return x.ti;
    if ((x.ti == 14 || x.ti == 29) && r.i > 0 && year(r.by)[r.i - 1].ti == x.ti) return (x.ti + 1) % 30;
    return _any(x, {'purnima'}) ? 14 : _any(x, {'amavasya'}) ? 29 : x.ti;
  }

  /// ১৪ পূর্ণিমা, ২৯ অমাবস্যা, না হলে -১
  int moonMark(Ref r) {
    final x = day(r);
    if (_any(x, {'purnima'})) return 14;
    if (_any(x, {'amavasya'})) return 29;
    if (x.ti != 14 && x.ti != 29) return -1;
    return rule == 'start' && r.i > 0 && year(r.by)[r.i - 1].ti == x.ti ? -1 : x.ti;
  }

  List<Item> monthItems(int by, int bm) {
    final ds = year(by);
    return [
      for (var i = 0; i < ds.length; i++)
        if (ds[i] case final x when x.bm == bm)
          if ([for (final e in x.ev) if (e.kind != 'marriage' && e.kind != 'vrat') e] case final ev when ev.isNotEmpty)
            Item(x, (by: by, i: i), colorKind(ev.first.kind), ev.map((e) => e.name).join(', '), '${gShort(x)}, ${weekDays[x.wd]} · ${tithiName(x.ti)}', ev.any((e) => e.kind == 'ekadashi') ? _paranaText((by: by, i: i)) : ''),
    ];
  }

  // ---------- এক দিনের পুরো পঞ্জিকা ----------
  double _end(double Function(double) f, PDay x, int mod) => Panjika.nextChange(f, x.sr, mod);

  List<Kv> highlights(Ref r) {
    final x = day(r), pr = add(r, -1), prev = day(pr);
    return [
      if (prev.ev.any((e) => e.kind == 'ekadashi')) for (final (m, q) in paranas(pr)) Kv('একাদশীর পারণ', span(q.$2, q.$3), kSub: '$m মতে'),
      for (final (j, w) in x.lagnas.indexed) Kv(j == 0 ? 'বিবাহের লগ্ন' : '', '${tmOn(x, w.from)} – ${tmOn(x, w.to)}', sub: '${rashis[w.rashi]} লগ্ন (${w.quality}), ${nakshatras[w.nak]}'),
    ];
  }

  List<Kv> five(Ref r) {
    final x = day(r);
    String till(double Function(double) f, int mod) => '${tmOn(x, _end(f, x, mod))} পর্যন্ত';
    return [
      Kv('তিথি', tithiName(x.ti), tail: ' (${paksha(x.ti)})', sub: till(Panjika.tithiF, 30)),
      Kv('বার', weekDays[x.wd]),
      Kv('নক্ষত্র', nakshatras[x.nak], sub: till(Panjika.nakF, 27)),
      Kv('যোগ', yogas[x.yoga], sub: till(Panjika.yogaF, 27)),
      Kv('করণ', karName(x.kar), sub: till(Panjika.karF, 60)),
    ];
  }

  String tithiEnd(PDay x) => tmOn(x, _end(Panjika.tithiF, x, 30));
  String nakEnd(PDay x) => tmOn(x, _end(Panjika.nakF, x, 27));

  List<Kv> detail(Ref r) {
    final x = day(r), len = x.ss - x.sr, seg = len / 8;
    String part(List<int> order) => span(x.sr + seg * (order[x.wd] - 1), x.sr + seg * order[x.wd]);
    String? orNone(double? t) => t == null ? 'নেই' : tm(t);
    final back = x.m < 4 ? 1 : 0;
    return [
      Kv('তিথি', tithiName(x.ti), sub: '${tithiEnd(x)} পর্যন্ত'),
      Kv('নক্ষত্র', nakshatras[x.nak], sub: '${nakEnd(x)} পর্যন্ত'),
      Kv('সূর্যোদয় – সূর্যাস্ত', span(x.sr, x.ss)),
      Kv('রাহুকাল', part(const [8, 2, 7, 5, 6, 4, 3])),
      Kv('চান্দ্র মাস', '${x.adhik ? 'অধিক ' : ''}${lMonths[x.lm]}, ${paksha(x.ti)}'),
      Kv('ঋতু', ritu[x.bm ~/ 2]),
      Kv('যোগ', yogas[x.yoga], sub: '${tmOn(x, _end(Panjika.yogaF, x, 27))} পর্যন্ত'),
      Kv('করণ', karName(x.kar), sub: '${tmOn(x, _end(Panjika.karF, x, 60))} পর্যন্ত'),
      Kv('চন্দ্র রাশি', rashis[x.moonR]),
      Kv('সূর্য রাশি', rashis[x.sunR]),
      Kv('চন্দ্রোদয় – চন্দ্রাস্ত', '${orNone(p.moon(x.y, x.m, x.d))} – ${orNone(p.moon(x.y, x.m, x.d, set: true))}'),
      Kv('অভিজিৎ মুহূর্ত', span(x.sr + len / 2 - len / 30, x.sr + len / 2 + len / 30)),
      Kv('যমগণ্ড', part(const [5, 4, 3, 2, 1, 7, 6])),
      Kv('গুলিক কাল', part(const [7, 6, 5, 4, 3, 2, 1])),
      Kv('শকাব্দ / সংবৎ', '${bnNum(x.y - 78 - back)} / ${bnNum(x.y + 57 - back)}'),
      ..._extra(x),
    ];
  }

  List<Kv> _extra(PDay x) {
    String any(double t) {
      final s = p.clock(t);
      return '${s.d != x.d ? '${bnNum(s.d)} ${gShortMonths[s.mo - 1]} ' : ''}${tm(t)}';
    }

    double moonSign(double t) => Panjika.sidMoon(t) / 30;
    final sign = Panjika.nextChange(moonSign, x.sr, 12);
    final bhadra = <String>[];
    var t = x.sr;
    for (var n = 0; t < x.srN && n < 6; n++) {
      final k = Panjika.karF(t).floor() % 60, e = Panjika.nextChange(Panjika.karF, t, 60);
      if (k > 0 && k < 57 && (k - 1) % 7 == 6) bhadra.add('${tmOn(x, t > x.sr ? t : x.sr)} – ${tmOn(x, e < x.srN ? e : x.srN)}');
      t = e + 1e-6;
    }
    double? sandhi;
    if (x.has('মহাষ্টমী')) {
      var s = x.sr - 1;
      for (var k = 0; k < 4; k++) {
        final e = Panjika.nextChange(Panjika.tithiF, s, 30);
        if (Panjika.tithiF(e - 1e-5).floor() % 30 == 7) {
          sandhi = e;
          break;
        }
        s = e + 1e-5;
      }
    }
    const min = 1 / 1440;
    const dik = ['পশ্চিম', 'পূর্ব', 'উত্তর', 'উত্তর', 'দক্ষিণ', 'পশ্চিম', 'পূর্ব'];
    final good = [for (final k in goodWorks.keys) if (x.good.contains(k)) goodWorks[k]!.$1];
    return [
      if (sandhi != null) Kv('সন্ধিপূজা', span(sandhi - 24 * min, sandhi + 24 * min)),
      Kv('তিথির সময়', '${tithiName(x.ti)}: ${any(Panjika.prevChange(Panjika.tithiF, x.sr, 30))} থেকে ${tithiEnd(x)} পর্যন্ত'),
      Kv('নক্ষত্রের পাদ', '${nakshatras[x.nak]}, ${bnNum(Panjika.sidMoon(x.sr) % (360 / 27) ~/ (360 / 108) + 1)} পাদ'),
      Kv('চন্দ্রের রাশি পরিবর্তন', sign < x.srN ? '${tmOn(x, sign)} থেকে ${rashis[(x.moonR + 1) % 12]} রাশিতে' : 'সারাদিন ${rashis[x.moonR]} রাশিতে'),
      Kv('দিনমান', _hm(x.ss - x.sr), sub: _danda(x.ss - x.sr)),
      Kv('রাত্রিমান', _hm(x.srN - x.ss), sub: _danda(x.srN - x.ss)),
      Kv('ব্রহ্ম মুহূর্ত', span(x.sr - 96 * min, x.sr - 48 * min)),
      Kv('গোধূলি', span(x.ss - 12 * min, x.ss + 12 * min)),
      Kv('প্রদোষ কাল', span(x.ss, x.ss + 72 * min)),
      Kv('দিকশূল', '${dik[x.wd]} দিকে যাত্রা নিষেধ'),
      if (x.grahan case (final at, final name)) Kv(name, 'মধ্য সময় প্রায় ${tmOn(x, at)}', sub: 'সব জায়গা থেকে দেখা নাও যেতে পারে'),
      Kv('ভদ্রা', bhadra.isEmpty ? 'নেই' : bhadra.join('\n')),
      if (x.moonR >= 10) const Kv('পঞ্চক', 'চলছে', sub: 'চন্দ্র কুম্ভ/মীন রাশিতে'),
      if (const {0, 8, 9, 17, 18, 26}.contains(x.nak)) Kv('গণ্ডমূল নক্ষত্র', nakshatras[x.nak]),
      Kv('সূর্যের নক্ষত্র', nakshatras[Panjika.sidSun(x.sr) ~/ (360 / 27)]),
      Kv('অয়ন', const {9, 10, 11, 0, 1, 2}.contains(x.sunR) ? 'উত্তরায়ণ' : 'দক্ষিণায়ন'),
      Kv('কলিযুগাব্দ', bnNum(x.y + 3101 - (x.m < 4 || (x.m == 4 && x.d < 14) ? 1 : 0))),
      if (x.hijri.isNotEmpty) Kv('হিজরি তারিখ', x.hijri, sub: 'চাঁদ দেখার উপর ±১ দিন হতে পারে'),
      Kv('শ্রাদ্ধ', '${tithiName(x.shr)} তিথির শ্রাদ্ধ', sub: x.pitri ? 'পিতৃপক্ষ চলছে' : ''),
      if (x.mrita.isNotEmpty || x.panchak) Kv('মৃতে দোষ', [if (x.mrita.isNotEmpty) x.mrita, if (x.panchak) 'পঞ্চক'].join(', ')),
      if (x.nishi) const Kv('পূর্ণিমা নিশি', 'আজ রাতে পূর্ণিমা'),
      if (good.isNotEmpty) Kv('শুভ কাজ', good.join(', ')),
    ];
  }

  List<Kv> grahas(Ref r) {
    final t = day(r).sr;
    String deg(double v) => '${rashis[v ~/ 30]} ${bnNum((v % 30).floor())}°';
    final rahu = Panjika.rahu(t);
    return [
      for (final (n, f) in <(String, double Function(double))>[
        ('সূর্য', Panjika.sidSun), ('চন্দ্র', Panjika.sidMoon), ('মঙ্গল', (j) => Panjika.planet('mars', j)), ('বুধ', (j) => Panjika.planet('merc', j)), //
        ('বৃহস্পতি', (j) => Panjika.planet('jup', j)), ('শুক্র', (j) => Panjika.planet('venus', j)), ('শনি', (j) => Panjika.planet('sat', j)),
      ])
        Kv(n, deg(f(t)), sub: n360(f(t + 1) - f(t)) > 180 ? 'বক্রী' : ''),
      Kv('রাহু', deg(rahu)),
      Kv('কেতু', deg(n360(rahu + 180))),
    ];
  }

  List<(String, String)> horas(Ref r) {
    const names = ['শনি', 'বৃহস্পতি', 'মঙ্গল', 'সূর্য', 'শুক্র', 'বুধ', 'চন্দ্র'], start = [3, 6, 2, 5, 1, 4, 0];
    final x = day(r), dl = (x.ss - x.sr) / 12, nl = (x.srN - x.ss) / 12;
    return [
      for (var k = 0; k < 24; k++)
        if (k < 12 ? (x.sr + dl * k, dl) : (x.ss + nl * (k - 12), nl) case (final st, final len)) (names[(start[x.wd] + k) % 7], '${tmOn(x, st)} – ${tmOn(x, st + len)}'),
    ];
  }

  List<(String, String, bool)> lagnas(Ref r) {
    final x = day(r);
    return [for (final (q, a, z) in p.lagnaSpans(x.sr, x.srN)) (rashis[q], '${tmOn(x, a)} – ${tmOn(x, z)}', lagnaQuality[q] == 'উত্তম')];
  }

  // ---------- রাশিফল ----------
  String moonToday(Ref r) {
    final x = day(r), t = Panjika.nextChange((j) => Panjika.sidMoon(j) / 30, x.sr, 12);
    return 'চন্দ্র আজ *${rashis[x.moonR]}* রাশিতে${t < x.srN ? ' · ${tmOn(x, t)} থেকে *${rashis[(x.moonR + 1) % 12]}*' : ''}';
  }

  String get howToday {
    final x = day(today), n = tithiName(x.ti);
    return 'আজ সূর্যোদয়ে (${tmOn(x, x.sr)}) *$n*, তাই সারা দিন $n। এই তিথি চলবে ${tithiEnd(x)} পর্যন্ত, তারপর ${tithiName((x.ti + 1) % 30)} শুরু; কাল সূর্যোদয়ে যে তিথি থাকবে, কাল সেটিই দেখাবে।';
  }
}

const gochar = [
  (true, 'মন ভালো থাকবে, খাওয়া-দাওয়া ও আরাম ভালো।'), (false, 'খরচ বা অর্থহানির সম্ভাবনা, কথায় সংযম রাখুন।'), (true, 'কাজে সাফল্য, সাহস ও লাভ বাড়বে।'), //
  (false, 'দুশ্চিন্তা ও অস্থিরতা, পরিবারে সতর্ক থাকুন।'), (false, 'কাজে বাধা, সন্তান বা পড়াশোনা নিয়ে চিন্তা।'), (true, 'শত্রুর উপর জয়, স্বাস্থ্য ভালো, ঋণ শোধের সুযোগ।'),
  (true, 'সঙ্গী ও বন্ধুর সাহায্য, আনন্দ ও প্রাপ্তি।'), (false, 'বিপদ ও দুর্ঘটনার ভয়, ভ্রমণে সাবধান।'), (false, 'ভাগ্যে বাধা, শরীর খারাপের সম্ভাবনা।'),
  (true, 'কাজে উন্নতি, সম্মান ও সাফল্য।'), (true, 'লাভ, আনন্দ ও মনোবাঞ্ছা পূরণ।'), (false, 'বাড়তি খরচ ও ক্ষতি, বিশ্রাম নিন।'),
];

// ---------- যোটক (অষ্টকূট) ----------
const _yoni = [0, 1, 2, 3, 3, 4, 5, 2, 5, 6, 6, 7, 8, 9, 8, 9, 10, 10, 4, 11, 12, 11, 13, 0, 13, 7, 1];
const _yoniEnemy = [(0, 8), (1, 13), (2, 11), (3, 12), (4, 10), (5, 6), (7, 9)];
const _gana = [0, 1, 2, 1, 0, 1, 0, 0, 2, 2, 1, 1, 0, 2, 0, 2, 0, 2, 2, 1, 1, 0, 2, 2, 1, 1, 0];
const _ganaNames = ['দেব', 'মনুষ্য', 'রাক্ষস'];
const _varna = [2, 1, 0, 3, 2, 1, 0, 3, 2, 1, 0, 3];
const _vashya = [0, 0, 1, 2, 3, 1, 1, 4, 1, 0, 1, 2];
const _lord = [2, 5, 3, 1, 0, 3, 5, 2, 4, 6, 6, 4];
const _friends = [
  ([1, 2, 4], [5, 6]), ([0, 3], <int>[]), ([0, 1, 4], [3]), ([0, 5], [1]), ([0, 1, 2], [3, 5]), ([3, 6], [0, 1]), ([3, 5], [0, 1, 2]), //
];
int _nadi(int i) => const [0, 1, 2, 2, 1, 0][i % 6];

({String who, List<(String, int, double)> rows, double total, String verdict, String faults}) jotok(int gn, int gp, int kn, int kp) {
  final gr = (gn * 4 + gp - 1) ~/ 9, br = (kn * 4 + kp - 1) ~/ 9;
  double tara(int a, int b) => const [3, 5, 7].contains(((b - a) % 27 + 1) % 9) ? 0 : 1.5;
  int rel(int a, int b) => _friends[a].$1.contains(b) ? 2 : _friends[a].$2.contains(b) ? 0 : 1;
  final a = _lord[gr], b = _lord[br];
  var gm = 5.0;
  if (a != b) {
    final r = rel(a, b) + rel(b, a);
    gm = const [0.0, .5, 3.0, 4.0, 5.0][r];
    if (r == 2 && rel(a, b) != 1) gm = 1;
  }
  final g1 = _gana[gn], g2 = _gana[kn], d = (gr - br) % 12 + 1, e = (br - gr) % 12 + 1;
  final badBhakut = const [(2, 12), (5, 9), (6, 8)].any((p) => (d == p.$1 && e == p.$2) || (d == p.$2 && e == p.$1));
  final yg = _yoni[gn], yb = _yoni[kn];
  final rows = <(String, int, double)>[
    ('বর্ণ', 1, _varna[gr] >= _varna[br] ? 1 : 0),
    ('বশ্য', 2, _vashya[gr] == _vashya[br] ? 2 : 1),
    ('তারা', 3, tara(kn, gn) + tara(gn, kn)),
    ('যোনি', 4, yg == yb ? 4 : _yoniEnemy.any((p) => p == (yg, yb) || p == (yb, yg)) ? 0 : 2),
    ('গ্রহমৈত্রী', 5, gm),
    ('গণ', 6, g1 == g2 ? 6 : g1 + g2 == 1 ? 5 : g1 + g2 == 2 ? 1 : 0),
    ('ভকূট', 7, badBhakut ? 0 : 7),
    ('নাড়ী', 8, _nadi(gn) == _nadi(kn) ? 0 : 8),
  ];
  final total = rows.fold(0.0, (s, x) => s + x.$3);
  return (
    who: 'বর: ${nakshatras[gn]}, ${rashis[gr]} রাশি, ${_ganaNames[g1]}গণ · কনে: ${nakshatras[kn]}, ${rashis[br]} রাশি, ${_ganaNames[g2]}গণ',
    rows: rows,
    total: total,
    verdict: total >= 24 ? 'খুব ভালো মিল' : total >= 18 ? 'মোটামুটি মিল (বিবাহ চলে)' : 'মিল কম — বিবাহ শুভ নয়',
    faults: [if (rows[7].$3 == 0) 'নাড়ী দোষ', if (rows[6].$3 == 0) 'ভকূট দোষ', if ((g1 == 2) != (g2 == 2)) 'গণ দোষ'].join(', '),
  );
}

String bnHalf(double v) => bnNum(v == v.roundToDouble() ? v.toInt() : v);

/// জন্ম নক্ষত্র ও রাশি
({int nak, int pada, List<Kv> rows}) birth(Panjika p, int y, int m, int d, int minutes) {
  final jd = p.jd0(y, m, d) + minutes / 1440, mo = Panjika.sidMoon(jd);
  final nak = mo ~/ (360 / 27), pada = mo % (360 / 27) ~/ (360 / 108) + 1, ra = mo ~/ 30, ti = Panjika.tithiF(jd).floor() % 30;
  return (
    nak: nak,
    pada: pada,
    rows: [
      Kv('জন্ম নক্ষত্র', '${nakshatras[nak]}, ${bnNum(pada)} পাদ'),
      Kv('জন্ম রাশি (চন্দ্র)', rashis[ra]),
      Kv('লগ্ন', rashis[p.ascendant(jd) ~/ 30]),
      Kv('সূর্য রাশি', rashis[Panjika.sidSun(jd) ~/ 30]),
      Kv('তিথি', '${tithiName(ti)}, ${paksha(ti)}'),
      Kv('গণ', '${_ganaNames[_gana[nak]]}গণ'),
      Kv('নাড়ী', const ['আদ্য', 'মধ্য', 'অন্ত্য'][_nadi(nak)]),
      Kv('বর্ণ', const ['শূদ্র', 'বৈশ্য', 'ক্ষত্রিয়', 'ব্রাহ্মণ'][_varna[ra]]),
    ]
  );
}

/// বছর-মাস-দিনে বয়স
(int, int, int) ageOf(DateTime b, DateTime t) {
  var y = t.year - b.year, m = t.month - b.month, d = t.day - b.day;
  if (d < 0) {
    m--;
    d += DateTime.utc(t.year, t.month, 0).day;
  }
  if (m < 0) {
    y--;
    m += 12;
  }
  return (y, m, d);
}

DateTime nextBirthday(DateTime b, DateTime t) {
  for (var y = t.year;; y++) {
    final leapless = b.month == 2 && b.day == 29 && DateTime.utc(y, 3, 0).day < 29;
    final n = DateTime.utc(y, b.month, leapless ? 28 : b.day);
    if (!n.isBefore(t)) return n;
  }
}
