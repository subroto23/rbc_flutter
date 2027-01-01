import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/features/services/notify_help_screen.dart';
import 'package:rbc_flutter_professional/features/panjika/day.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';

/// ListView নয়: পর্দার বাইরের অংশও আঁকা থাকতে হয়, নইলে ডাউনলোডের সময় প্যাডের ছবি তোলা যায় না।
Widget page(List<Widget> children) => SingleChildScrollView(padding: po(l: 12, r: 12, t: 10, b: 24), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, child: vs(children));

/// আগের দিন / পরের দিন
Widget _dayNav(Widget mid, VoidCallback prev, VoidCallback next) {
  Widget arrow(String label, String t, VoidCallback f) => Tap(label: label, onTap: f, child: SizedBox(width: 44, height: 44, child: Center(child: K(t, s: 30, lh: 34, c: P.brand))));
  return card(hs([arrow('আগের দিন', '‹', prev), ex(mid), arrow('পরের দিন', '›', next)], gap: 8), r: 12, p: pa(8));
}

Widget _small(String t, VoidCallback f) => Tap(onTap: f, child: K(t, s: 12.5, c: P.brand, deco: TextDecoration.underline));

// ---------- পঞ্চাঙ্গ ----------
class PanchTab extends StatefulWidget {
  const PanchTab({super.key});

  @override
  State<PanchTab> createState() => _PanchTabState();
}

class _PanchTabState extends State<PanchTab> {
  Ref? at;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), r = at ?? a.today, x = a.day(r);
    void move(int n) => setState(() => at = a.add(r, n));
    return page([
      _dayNav(
        hs([
          box(vs([K(bnNum(x.bd), s: 34, lh: 34, c: P.brand, align: TextAlign.center), K('${bMonths[x.bm]} ${bnNum(r.by)}', s: 13, lh: 17.6, c: P.muted)], x: CrossAxisAlignment.center),
              border: const Border(right: BorderSide(color: P.line)), p: po(r: 14)),
          fx(vs([K(weekDays[x.wd], lh: 20.9), K(a.g(x), lh: 20.9), if (x.hijri.isNotEmpty) K(x.hijri, s: 12.9, lh: 20.9, c: P.muted)], x: left)),
        ], gap: 14, m: MainAxisAlignment.center),
        () => move(-1),
        () => move(1),
      ),
      gapH(10),
      hs([_small(at == null ? 'আজ' : 'আজকে ফিরুন', () => setState(() => at = null))]),
      sub('পঞ্চাঙ্গ'),
      box(kv(a.five(r)), bg: Colors.white, bd: P.faint),
      sub('বিস্তারিত'),
      DayCard(r, head: false),
    ]);
  }
}

// ---------- রাশিফল ----------
class RashiTab extends StatefulWidget {
  const RashiTab({super.key});

  @override
  State<RashiTab> createState() => _RashiTabState();
}

class _RashiTabState extends State<RashiTab> {
  Ref? at;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), r = at ?? a.today, x = a.day(r);
    Widget one(int i) {
      final h = (x.moonR - i) % 12;
      final (good, text) = gochar[h];
      return card(
        vs([
          hs([
            box(Center(child: Text('${String.fromCharCode(0x2648 + i)}\uFE0E', style: const TextStyle(fontSize: 16, height: 1.2, color: P.brand))), w: 30, h: 30, r: 15, bg: const Color(0xFFF6EFE9)),
            ex(K(rashis[i], s: 16.5, max: 1)),
            box(K(good ? 'শুভ' : 'সাবধান', s: 11.5, c: good ? const Color(0xFF1D6B3A) : const Color(0xFFA32A1C)), bg: good ? const Color(0xFFE6F3EA) : const Color(0xFFFBE9E7), r: 99, p: pd(8, 1)),
          ], gap: 7),
          K(text, s: 13.5, lh: 19.6),
          K('চন্দ্র ${bnNum(h + 1)}ম ঘরে', s: 12.5, c: P.rel),
        ], gap: 6),
        r: 14,
        p: po(l: 11, r: 11, t: 11, b: 9),
      );
    }

    return page([
      _dayNav(
        vs([K('${a.b(x, r.by)}, ${weekDays[x.wd]}', s: 17, lh: 22.9, align: TextAlign.center), K(a.g(x), s: 13.5, lh: 18.2, c: P.muted, align: TextAlign.center)]),
        () => setState(() => at = a.add(r, -1)),
        () => setState(() => at = a.add(r, 1)),
      ),
      Padding(
        padding: po(l: 2, r: 2, t: 14, b: 12),
        child: hs([ex(K(a.moonToday(r), s: 14, boldC: P.brand)), if (at != null) _small('আজকে ফিরুন', () => setState(() => at = null))], gap: 10),
      ),
      for (var i = 0; i < 12; i += 2) Padding(padding: po(b: 9), child: IntrinsicHeight(child: hs([ex(one(i)), ex(one(i + 1))], gap: 9, x: CrossAxisAlignment.stretch))),
      const K('জন্ম রাশি থেকে চন্দ্র কোন ঘরে আছে, সেই অনুযায়ী ফল (চন্দ্রের গোচর)।', s: 13.5, c: P.muted),
    ]);
  }
}

// ---------- তারিখের ঘর ----------
DateTime _first(Almanac a) => DateTime.utc(a.minYear + 593, 4, 16);
DateTime _last(Almanac a) => DateTime.utc(a.maxYear + 594, 4, 12);
DateTime _utc(PDay x) => DateTime.utc(x.y, x.m, x.d);
DateTime _today(Almanac a) => DateTime.utc(a.date.$1, a.date.$2, a.date.$3);
Ref? _find(Almanac a, DateTime d) => a.find(d.year, d.month, d.day);

/// বাংলা তারিখের তিন ঘর: বছর, মাস, দিন
class _BnDate extends StatelessWidget {
  const _BnDate({required this.by, required this.bm, required this.bd, required this.onChange, this.s = 13.5});

  final String by, bd;
  final int bm;
  final double s;
  final void Function(String by, int bm, String bd) onChange;

  @override
  Widget build(BuildContext context) => hs([
        ex(labeled('বঙ্গাব্দ', Entry(value: by, number: true, onChanged: (v) => onChange(v, bm, bd)), s: s), 3),
        ex(labeled('মাস', Select(title: 'বাংলা মাস', value: bm, options: [for (final (i, m) in bMonths.indexed) (i, m)], onChange: (v) => onChange(by, v, bd)), s: s), 4),
        ex(labeled('তারিখ', Entry(value: bd, number: true, onChanged: (v) => onChange(by, bm, v)), s: s), 2),
      ], gap: 10, x: CrossAxisAlignment.end);
}

/// বাংলা তারিখ থেকে দিন; না পেলে কারণ
(Ref?, String) _fromBn(Almanac a, String year, int bm, String date) {
  final by = int.tryParse(year) ?? 0, bd = int.tryParse(date) ?? 0;
  if (by < a.minYear || by > a.maxYear) return (null, '${bnNum(a.minYear)} থেকে ${bnNum(a.maxYear)} বঙ্গাব্দের মধ্যে বছর দিন।');
  final ds = a.year(by), i = ds.indexWhere((x) => x.bm == bm && x.bd == bd);
  if (i >= 0) return ((by: by, i: i), '');
  return (null, '${bnNum(by)} সালের ${bMonths[bm]} মাস ${bnNum(ds.where((x) => x.bm == bm).length)} দিনের, ${bnNum(bd)} তারিখ নেই।');
}

Widget _tool(List<Widget> children, {double r = 16, double p = 14}) => box(vs(children), bg: Colors.white, bd: P.line, r: r, p: pa(p), shadow: const [BoxShadow(color: Color(0x0A3C190F), offset: Offset(0, 1), blurRadius: 2)]);

Widget _tile(String label, String value, [String small = '']) => card(
      vs([K(label, s: 12.5, c: P.muted), K(value, s: 19, lh: 24.7), if (small.isNotEmpty) K(small, s: 12.5, c: P.muted)], gap: 2, x: left),
      r: 14,
      p: pd(14, 12),
    );

Widget _tiles(List<Widget> all) => vs([
      for (var i = 0; i < all.length; i += 2) IntrinsicHeight(child: hs([ex(all[i]), ex(i + 1 < all.length ? all[i + 1] : const SizedBox())], gap: 10, x: CrossAxisAlignment.stretch)),
    ], gap: 10);

Widget _h3(String t) => Padding(padding: po(l: 2, r: 2, t: 26, b: 14), child: K(t, s: 17));

// ---------- যেকোনো দিন ----------
class DayTab extends StatefulWidget {
  const DayTab({super.key});

  @override
  State<DayTab> createState() => _DayTabState();
}

class _DayTabState extends State<DayTab> {
  final _out = GlobalKey();
  Ref? at;
  String mode = 'g', msg = '', quick = '', by = '', bd = '';
  DateTime? g;
  int bm = 0;
  bool _set = false;

  void _fill(Almanac a) {
    final r = at ?? a.today, x = a.day(r);
    g = _utc(x);
    by = '${r.by}';
    bm = x.bm;
    bd = '${x.bd}';
  }

  void _show(Almanac a, Ref? r, {String q = ''}) {
    setState(() {
      at = r;
      msg = '';
      quick = q;
      _fill(a);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_out.currentContext case final c? when c.mounted) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 300));
    });
  }

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context);
    if (!_set) {
      _fill(a);
      _set = true;
    }
    final r = at ?? a.today, x = a.day(r), names = a.events(x);
    Ref? soon(String kind) => a.next((d) => d.ev.any((e) => e.kind == kind), from: a.add(a.today, 1));
    Widget nav(String icon, String label, int n) => Tap(
          label: label,
          onTap: () => setState(() {
            at = a.add(r, n);
            quick = '';
            _fill(a);
          }),
          child: box(Center(child: PIcon(icon, size: 22, c: Colors.white, stroke: 2)), w: 40, h: 40, r: 20, bg: Colors.white.withValues(alpha: .08), bd: Colors.white.withValues(alpha: .3)),
        );
    return page([
      _tool([
        Seg(value: mode, options: const [('g', 'ইংরেজি তারিখে'), ('b', 'বাংলা তারিখে')], onChange: (v) => setState(() => mode = v)),
        gapH(14),
        if (mode == 'g')
          labeled('ইংরেজি তারিখ', DayField(value: g, first: _first(a), last: _last(a), onChanged: (v) => setState(() => g = v)))
        else
          _BnDate(by: by, bm: bm, bd: bd, onChange: (y, m, d) => setState(() {
                by = y;
                bm = m;
                bd = d;
              })),
        gapH(26),
        Primary('পঞ্জিকা দেখুন', onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          final (found, why) = mode == 'g' ? (_find(a, g!), 'এই তারিখ পাওয়া যায়নি।') : _fromBn(a, by, bm, bd);
          found == null ? setState(() => msg = why) : _show(a, found);
        }),
        if (msg.isNotEmpty) Padding(padding: po(t: 8), child: K(msg, c: P.bad)),
        gapH(14),
        Dashed(c: P.line, child: const SizedBox(height: 0, width: double.infinity)),
        gapH(14),
        hScroll([
          for (final (k, n) in const [('today', 'আজ'), ('tom', 'আগামীকাল'), ('ekadashi', 'পরের একাদশী'), ('purnima', 'পরের পূর্ণিমা'), ('amavasya', 'পরের অমাবস্যা')])
            Tap(
              onTap: () => _show(a, k == 'today' ? null : k == 'tom' ? a.add(a.today, 1) : soon(k), q: k),
              child: box(K(n, s: 14, c: quick == k ? Colors.white : const Color(0xFF4B4541)), bg: quick == k ? P.brand : const Color(0xFFFAF7F5), bd: quick == k ? P.brand : P.line, r: 99, p: pd(14, 6)),
            ),
        ], gap: 8),
      ]),
      gapH(18),
      box(
        Stack(children: [
          Positioned(left: -70, bottom: -90, child: box(null, w: 220, h: 220, r: 110, bg: Colors.white.withValues(alpha: .05))),
          Positioned(right: -50, top: -70, child: box(null, w: 180, h: 180, r: 90, bg: const Color(0x1AF5C46B))),
          Padding(
            padding: pd(14, 22),
            child: hs([
              nav('prev', 'আগের দিন', -1),
              ex(vs([
                K('${weekDays[x.wd]} · ${a.rel(x)}', s: 14.5, c: P.gold, align: TextAlign.center),
                gapH(6),
                K(bnNum(x.bd), s: 62, lh: 62, c: Colors.white, align: TextAlign.center),
                gapH(2),
                K('${bMonths[x.bm]} ${bnNum(r.by)}', s: 22, c: Colors.white, align: TextAlign.center),
                gapH(4),
                K('${a.g(x)}${x.hijri.isEmpty ? '' : ' · ${x.hijri}'}', s: 14.5, c: const Color(0xFFF3D3D3), align: TextAlign.center),
              ])),
              nav('next', 'পরের দিন', 1),
            ], gap: 10),
          ),
        ]),
        key: _out,
        bg: P.brand,
        r: 20,
        clip: true,
      ),
      if (names.isNotEmpty || x.lagnas.isNotEmpty)
        Padding(
          padding: po(t: 12),
          child: wr([
            for (final n in [for (final e in names) e.name, if (x.lagnas.isNotEmpty) 'বিবাহের দিন']) box(K(n, s: 13.5, c: const Color(0xFF4B4541)), bg: const Color(0xFFF3EEEB), r: 99, p: pd(12, 3)),
          ], gap: 6),
        ),
      gapH(14),
      _tiles([
        _tile('তিথি', tithiName(x.ti), '${paksha(x.ti)} · ${a.tithiEnd(x)} পর্যন্ত'),
        _tile('নক্ষত্র', nakshatras[x.nak], '${a.nakEnd(x)} পর্যন্ত'),
        _tile('সূর্যোদয়', a.clockOnly(x.sr), a.tm(x.sr).split(' ')[0]),
        _tile('সূর্যাস্ত', a.clockOnly(x.ss), a.tm(x.ss).split(' ')[0]),
      ]),
      _h3('সম্পূর্ণ পঞ্জিকা'),
      DayCard(r, head: false, r: 16),
    ]);
  }
}

// ---------- বয়স হিসাব ----------
class AgeTab extends StatefulWidget {
  const AgeTab({super.key});

  @override
  State<AgeTab> createState() => _AgeTabState();
}

class _AgeTabState extends State<AgeTab> {
  DateTime? born, till;
  String msg = '';

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), to = till ?? _today(a), ok = born != null && !born!.isAfter(to);
    return page([
      _tool([
        labeled('জন্ম তারিখ', DayField(value: born, first: _first(a), last: _today(a), onChanged: (v) => setState(() {
                born = v;
                msg = '';
              }))),
        gapH(12),
        labeled('যে তারিখ পর্যন্ত', DayField(value: to, first: _first(a), last: _last(a), onChanged: (v) => setState(() => till = v))),
        gapH(26),
        Primary('বয়স দেখুন', onTap: () => setState(() => msg = born == null ? 'জন্ম তারিখ দিন।' : '')),
        gapH(14),
        if (msg.isNotEmpty || (born != null && !ok)) K(msg.isEmpty ? 'জন্ম তারিখ শেষ তারিখের পরে হতে পারে না।' : msg, c: P.bad),
      ]),
      gapH(18),
      if (ok)
        ..._result(a, born!, to)
      else
        Dashed(
          c: const Color(0xFFD9CFC9),
          r: 18,
          p: pd(16, 34),
          child: const Column(children: [PIcon('age', size: 44, c: Color(0xFFC9A9A0), stroke: 1.5), SizedBox(height: 8), K('জন্ম তারিখ দিন, সঙ্গে সঙ্গে বয়স দেখাবে।', c: P.muted, align: TextAlign.center)]),
        ),
    ]);
  }

  List<Widget> _result(Almanac a, DateTime b, DateTime t) {
    final (y, m, d) = ageOf(b, t);
    final days = t.difference(b).inDays, nb = nextBirthday(b, t), leftDays = nb.difference(t).inDays;
    final at = _find(a, b), x = at == null ? null : a.day(at), year = nb.difference(DateTime.utc(nb.year - 1, nb.month, nb.day)).inDays;
    String n(int v) => bnNum(NumberFormat.decimalPattern('en_IN').format(v));
    String wd(DateTime v) => weekDays[v.weekday % 7];
    final bng = x == null ? null : _bnBirthday(a, x, t);
    Widget part(int v, String label) => ex(box(
          vs([K(bnNum(v), s: 32, lh: 35.2, c: Colors.white, align: TextAlign.center), K(label, s: 14, c: const Color(0xFFF6DADA), align: TextAlign.center)]),
          bg: Colors.white.withValues(alpha: .1),
          r: 14,
          p: po(l: 10, r: 10, t: 8, b: 6),
        ));
    Widget next(String label, String big, String small) => card(
          Stack(children: [
            Padding(padding: po(l: 19, r: 16, t: 14, b: 14), child: vs([K(label, s: 12.5, c: P.muted), K(big, s: 18), K(small, s: 13, c: P.muted)], gap: 2, x: left)),
            const Positioned(left: 0, top: 0, bottom: 0, width: 4, child: ColoredBox(color: P.brand)),
          ]),
          r: 14,
        );
    return [
      box(
        Stack(children: [
          Positioned(right: -60, top: -60, child: box(null, w: 180, h: 180, r: 90, bg: Colors.white.withValues(alpha: .06))),
          Padding(
            padding: po(l: 20, r: 20, t: 24, b: 20),
            child: vs([
              K(leftDays == 0 ? 'শুভ জন্মদিন!' : 'আপনার বয়স', s: leftDays == 0 ? 20 : 14, c: leftDays == 0 ? P.gold : const Color(0xFFF3CFCF), align: TextAlign.center),
              gapH(6),
              hs([part(y, 'বছর'), part(m, 'মাস'), part(d, 'দিন')], gap: 10),
              gapH(18),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: leftDays == 0 ? 1 : (1 - leftDays / year).clamp(0, 1).toDouble(), minHeight: 6, color: P.gold, backgroundColor: Colors.white.withValues(alpha: .18)),
              ),
              gapH(14),
              K(leftDays == 0 ? 'আজ আপনার জন্মদিন' : 'পরের জন্মদিন আর *${bnNum(leftDays)} দিন* পর', s: 14.5, c: const Color(0xFFF6DADA), boldC: Colors.white, align: TextAlign.center),
            ]),
          ),
        ]),
        bg: P.brand,
        r: 20,
        clip: true,
      ),
      _h3('জীবনের হিসাব'),
      _tiles([
        _tile('মোট দিন', n(days), 'দিন'),
        _tile('মোট সপ্তাহ', n(days ~/ 7), 'এবং ${bnNum(days % 7)} দিন'),
        _tile('মোট মাস', bnNum(y * 12 + m), 'এবং ${bnNum(d)} দিন'),
        _tile('মোট ঘণ্টা', n(days * 24), 'প্রায়'),
      ]),
      _h3('জন্মদিনের পঞ্জিকা'),
      _tiles([
        _tile('জন্মের বার', wd(b)),
        if (x != null) ...[
          _tile('বাংলা জন্মতারিখ', a.b(x, at!.by)),
          _tile('জন্মতিথি', tithiName(x.ti), paksha(x.ti)),
          _tile('জন্ম নক্ষত্র', nakshatras[x.nak], 'সূর্যোদয়ের সময়ের'),
        ],
      ]),
      if (at != null) Padding(padding: po(l: 2, t: 12), child: Align(alignment: Alignment.centerLeft, child: Builder(builder: (c) => link('জন্মদিনের সম্পূর্ণ পঞ্জিকা দেখুন ›', () => openDay(c, at))))),
      _h3('পরের জন্মদিন'),
      next('ইংরেজি তারিখে', '${bnNum(nb.day)} ${gMonths[nb.month - 1]} ${bnNum(nb.year)}', '${wd(nb)}${leftDays == 0 ? ' · আজ' : ' · আর ${bnNum(leftDays)} দিন'}'),
      if (bng != null) ...[gapH(10), next('বাংলা তারিখে', bng.$1, bng.$2)],
    ];
  }

  /// বাংলা তারিখ ধরে পরের জন্মদিন
  (String, String)? _bnBirthday(Almanac a, PDay x, DateTime t) {
    final from = a.yearOf(t.year, t.month, t.day);
    for (var by = from; by <= from + 1 && by <= a.maxYear; by++) {
      final month = [for (final z in a.year(by)) if (z.bm == x.bm) z], z = month.where((z) => z.bd == x.bd).firstOrNull ?? month.last;
      if (!_utc(z).isBefore(t)) return (a.b(z, by), '${a.g(z)}, ${weekDays[z.wd]}');
    }
    return null;
  }
}

// ---------- তারিখ রূপান্তর ও জন্ম নক্ষত্র ----------
class ConvertTab extends StatefulWidget {
  const ConvertTab({super.key});

  @override
  State<ConvertTab> createState() => _ConvertTabState();
}

class _ConvertTabState extends State<ConvertTab> {
  String mode = 'g', by = '', bd = '';
  int bm = 0;
  DateTime? g, born;
  TimeOfDay time = const TimeOfDay(hour: 6, minute: 0);
  ({int nak, int pada, List<Kv> rows})? star;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context);
    if (g == null) {
      final x = a.day(a.today);
      g = born = _utc(x);
      by = '${a.today.by}';
      bm = x.bm;
      bd = '${x.bd}';
    }
    final (r, why) = mode == 'g' ? (_find(a, g!), 'এই তারিখের তথ্য পাওয়া যায়নি।') : _fromBn(a, by, bm, bd);
    return page([
      _tool([
        Seg(value: mode, options: const [('g', 'ইংরেজি → বাংলা'), ('b', 'বাংলা → ইংরেজি')], onChange: (v) => setState(() => mode = v)),
        gapH(14),
        if (mode == 'g')
          labeled('ইংরেজি তারিখ', DayField(value: g, first: _first(a), last: _last(a), onChanged: (v) => setState(() => g = v)), s: 14)
        else
          _BnDate(by: by, bm: bm, bd: bd, s: 14, onChange: (y, m, d) => setState(() {
                by = y;
                bm = m;
                bd = d;
              })),
        gapH(26),
        Primary(mode == 'g' ? 'বাংলা তারিখ দেখুন' : 'ইংরেজি তারিখ দেখুন', onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() {});
        }),
        gapH(30),
        if (r == null) K(why, c: P.bad) else _result(a, r),
      ], r: 18, p: 18),
      gapH(16),
      const K('জন্ম নক্ষত্র ও রাশি নির্ণয়', s: 19),
      gapH(12),
      _tool([
        hs([
          ex(labeled('জন্ম তারিখ', DayField(value: born, first: _first(a), last: _last(a), onChanged: (v) => setState(() => born = v)))),
          ex(labeled('জন্মের সময়', ClockField(value: time, onChanged: (v) => setState(() => time = v)))),
        ], gap: 10),
        gapH(10),
        Align(
          alignment: Alignment.centerLeft,
          child: Primary('নক্ষত্র ও রাশি দেখুন', s: 15, full: false, onTap: () => setState(() => star = birth(a.p, born!.year, born!.month, born!.day, time.hour * 60 + time.minute))),
        ),
        if (star case final s?) ...[
          gapH(24),
          card(kv(s.rows), r: 10),
          gapH(6),
          K('লোকেশন: ${a.place.name}। সময় ${a.abroad ? 'ওই জায়গার' : 'বাংলাদেশ'} সময় ধরে।', s: 13.5, lh: 21.6, c: P.muted),
          gapH(8),
          Align(
            alignment: Alignment.centerLeft,
            child: vs([
              Primary('যোটকে বর হিসেবে বসান', s: 15, full: false, onTap: () => _toPair(true)),
              Primary('যোটকে কনে হিসেবে বসান', s: 15, full: false, line: true, onTap: () => _toPair(false)),
            ], gap: 8, x: left),
          ),
        ],
      ], r: 18, p: 18),
    ]);
  }

  void _toPair(bool groom) {
    final pan = Pan.at(context), s = star!;
    groom ? pan.pair.setGroom(s.nak, s.pada) : pan.pair.setBride(s.nak, s.pada);
    pan.pair.shown = true;
    pan.go('jotok');
  }

  Widget _result(Almanac a, Ref r) {
    final x = a.day(r), bn = a.b(x, r.by), en = a.g(x), names = a.events(x);
    return box(
      vs([
        K('${mode == 'g' ? en : bn} =', s: 14, c: P.muted),
        K(mode == 'g' ? bn : en, s: 24, lh: 30, c: P.brand),
        K('${weekDays[x.wd]} · ${tithiName(x.ti)}, ${paksha(x.ti)} · ${nakshatras[x.nak]} নক্ষত্র', s: 14.5, c: const Color(0xFF4A3F38)),
        if (names.isNotEmpty) K(names.map((e) => e.name).join(' · '), s: 14, c: const Color(0xFF9F1D1D)),
        gapH(4),
        wr([
          link('পুরো পঞ্জিকা দেখুন ›', () => openDay(context, r)),
          Tap(
            onTap: () => setState(() {
              if (mode == 'g') {
                mode = 'b';
                by = '${r.by}';
                bm = x.bm;
                bd = '${x.bd}';
              } else {
                mode = 'g';
                g = _utc(x);
              }
            }),
            child: hs([const K('উল্টো দিকে রূপান্তর', c: P.brand), const PIcon('swap', size: 15, stroke: 2)], gap: 5, min: true),
          ),
        ], gap: 18, run: 6),
      ], gap: 6, x: left),
      bd: const Color(0xFFF1DCCD),
      r: 14,
      p: pd(18, 16),
      grad: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [P.cream, Color(0xFFFBEEE6)]),
    );
  }
}

// ---------- যোটক ----------
class PairTab extends StatefulWidget {
  const PairTab({super.key});

  @override
  State<PairTab> createState() => _PairTabState();
}

class _PairTabState extends State<PairTab> {
  @override
  Widget build(BuildContext context) {
    final p = Pan.at(context).pair, naks = [for (final (i, n) in nakshatras.indexed) (i, n)];
    const padas = [(1, '১ম পাদ'), (2, '২য় পাদ'), (3, '৩য় পাদ'), (4, '৪র্থ পাদ')];
    Widget who(String label, String short, int nak, int pada, void Function(int nak, int pada) set, bool line) => box(
          vs([
            K(label, c: P.muted),
            hs([
              ex(Select(title: label, value: nak, options: naks, c: P.muted, onChange: (v) => setState(() => set(v, pada)))),
              ex(Select(title: '$short পাদ', value: pada, options: padas, c: P.muted, onChange: (v) => setState(() => set(nak, v)))),
            ], gap: 8),
          ], gap: 8),
          border: line ? topLine(P.line) : null,
          p: pd(14, 12),
        );
    final r = p.shown ? jotok(p.groom, p.groomPada, p.bride, p.bridePada) : null;
    return page([
      gapH(4),
      const K('বর-কনে যোটক বিচার (অষ্টকূট)', s: 19),
      gapH(12),
      box(
        vs([
          who('বরের জন্ম নক্ষত্র', 'বরের', p.groom, p.groomPada, p.setGroom, false),
          who('কনের জন্ম নক্ষত্র', 'কনের', p.bride, p.bridePada, p.setBride, true),
        ]),
        bg: Colors.white,
        bd: P.line,
      ),
      gapH(14),
      Align(alignment: Alignment.centerLeft, child: Primary('যোটক দেখুন', h: 48, r: 0, p: 24, full: false, onTap: () => setState(() => p.shown = true))),
      if (r != null) ...[
        gapH(29),
        K(r.who),
        gapH(15),
        box(kv([for (final (n, max, v) in r.rows) Kv(n, '${bnHalf(v)} / ${bnNum(max)}')]), bg: Colors.white, bd: P.line),
        gapH(12),
        K('মোট: ${bnHalf(r.total)} / ৩৬ — ${r.verdict}', s: 28, c: r.total >= 24 ? P.good : r.total >= 18 ? const Color(0xFFA16207) : P.bad),
        if (r.faults.isNotEmpty) Padding(padding: po(t: 15), child: K('দোষ: ${r.faults}', c: P.bad)),
      ],
    ]);
  }
}

// ---------- সেটিংস ----------
Widget setCard(String title, List<Widget> children, {double gap = 4}) => box(
      vs([K(title, s: 18), gapH(gap), ...children]),
      bg: Colors.white,
      bd: P.line,
      r: 18,
      p: po(l: 18, r: 18, t: 18, b: 14),
      mg: po(b: 14),
      shadow: const [BoxShadow(color: Color(0x0A3C190F), offset: Offset(0, 1), blurRadius: 2)],
    );

Widget smallNote(String t) => Padding(padding: po(t: 10), child: K(t, s: 13.5, lh: 21.6, c: P.muted));

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  String msg = 'আপনি এই বাটনে চাপ না দিলে লোকেশনের অনুমতি চাওয়া হবে না।';
  bool busy = false;

  Future<void> _here(Almanac a) async {
    setState(() {
      busy = true;
      msg = 'লোকেশন নেওয়া হচ্ছে…';
    });
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        msg = 'লোকেশনের অনুমতি পাওয়া যায়নি। তালিকা থেকে জেলা বাছাই করুন।';
      } else {
        final at = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)));
        a.setPlace(Place('আমার অবস্থান', at.latitude, at.longitude, _zoneNear(at.latitude, at.longitude)));
        msg = 'আপনার অবস্থান অনুযায়ী সময় দেখানো হচ্ছে।';
      }
    } catch (_) {
      msg = 'লোকেশন পাওয়া যায়নি। ফোনের লোকেশন চালু করে আবার চেষ্টা করুন, বা তালিকা থেকে বাছাই করুন।';
    }
    if (mounted) setState(() => busy = false);
  }

  /// ফোনের সময় বাংলাদেশের হলে বাংলাদেশ, নইলে ফোনের সময়ের সাথে মেলে এমন সবচেয়ে কাছের শহরের সময়
  String _zoneNear(double lat, double lon) {
    final now = DateTime.now(), off = now.timeZoneOffset.inMinutes;
    double far(Place p) {
      final dx = ((p.lon - lon + 540) % 360 - 180).abs(), dy = p.lat - lat;
      return dx * dx + dy * dy;
    }

    final same = [
      for (final p in places)
        if ((Panjika(lat: p.lat, lon: p.lon, zone: p.zone).offMs(now.millisecondsSinceEpoch.toDouble()) / 60000).round() == off) p,
    ]..sort((x, y) => far(x).compareTo(far(y)));
    return same.isEmpty ? '' : same.first.zone;
  }

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), known = places.any((p) => p.name == a.place.name);
    Widget rule(String v, String title, String text) {
      final on = a.rule == v;
      return Tap(
        onTap: () => a.setRule(v),
        child: box(
          hs([
            box(on ? Center(child: box(null, w: 10, h: 10, r: 5, bg: P.brand)) : null, w: 18, h: 18, r: 9, bg: Colors.white, bd: on ? P.brand : P.muted, bw: on ? 2 : 1, mg: po(t: 4)),
            ex(vs([K(title), gapH(3), K(text, s: 13.5, lh: 21.6, c: P.muted)])),
          ], gap: 6, x: top),
          bg: on ? const Color(0xFFFDF6F3) : null,
          bd: on ? P.brand : P.line,
          r: 14,
          p: pa(14),
        ),
      );
    }

    return page([
      setCard('লোকেশন', [
        const K('সূর্যোদয়, তিথির সময়, রাহুকাল সব এই জায়গার সূর্যোদয় ধরে হয়। ডিফল্ট: ঢাকা।', s: 14.5, lh: 23.2, c: P.muted),
        gapH(12),
        labeled(
          'জেলা বা শহর',
          Select<String>(title: 'জেলা বা শহর', value: a.place.name, label: known ? null : a.place.name, options: [for (final p in places) (p.name, p.name)], onChange: (v) {
            a.setPlace(places.firstWhere((p) => p.name == v));
            setState(() => msg = '$v অনুযায়ী সময় দেখানো হচ্ছে।');
          }),
        ),
        gapH(28),
        Primary('আমার অবস্থান ব্যবহার করুন', icon: 'pin', s: 15, r: 12, onTap: busy ? null : () => _here(a)),
        gapH(24),
        Primary('ডিফল্টে ফিরুন', soft: true, s: 15, r: 12, onTap: () {
          a.setPlace(dhaka);
          setState(() => msg = 'ডিফল্ট লোকেশন (ঢাকা) ঠিক করা হয়েছে।');
        }),
        smallNote(msg),
      ]),
      setCard('তিথি কোন দিনে দেখাবে', [
        gapH(4),
        rule('udaya', 'সূর্যোদয়ের তিথি (উদয়া তিথি)', 'সূর্যোদয়ের সময় যে তিথি চলে, সারা দিন সেই তিথি। প্রচলিত শাস্ত্রীয় নিয়ম। ডিফল্ট।'),
        gapH(10),
        rule('start', 'তিথি যেদিন শুরু', 'পূর্ণিমা, অমাবস্যা ও একাদশী সেই দিনে দেখাবে, যে দিনের (সূর্যোদয় থেকে পরের সূর্যোদয়) মধ্যে তিথিটি শুরু হয়। রাতের পূজার হিসাবে এই নিয়মও প্রচলিত।'),
        smallNote('একাদশীর উপবাস ও পারণ সাধারণত সূর্যোদয়ের নিয়মে পালন হয়। দুই নিয়মেই তিথির শুরু ও শেষের সময় একই থাকে।'),
      ]),
      const NotifyCard(),
    ]);
  }
}

/// প্রতিদিনের খবর চালু-বন্ধ
class NotifyCard extends StatefulWidget {
  const NotifyCard({super.key});

  @override
  State<NotifyCard> createState() => _NotifyCardState();
}

class _NotifyCardState extends State<NotifyCard> {
  String msg = '';

  Future<void> _set(bool on) async {
    var ok = true;
    try {
      on ? ok = await PanjikaNotify.instance.turnOn() : await PanjikaNotify.instance.turnOff();
    } catch (e) {
      debugPrint('panjika notify: $e');
      ok = false;
    }
    if (mounted) setState(() => msg = ok ? '' : 'চালু করা যায়নি। ফোনের সেটিংসে এই অ্যাপের নোটিফিকেশনের অনুমতি দিন।');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: PanjikaNotify.instance,
        builder: (_, __) => setCard('দৈনিক নোটিফিকেশন', [
          hs([
            ex(const K('সকাল ৬:৩০-এ আজকের তিথি ও পূজা, রাত ৮টায় আগামীকালের খবর। ইন্টারনেট ছাড়াও আসে।', s: 14.5, lh: 23.2, c: P.muted)),
            Switch(value: PanjikaNotify.instance.enabled, activeTrackColor: P.brand, activeThumbColor: Colors.white, onChanged: _set),
          ], gap: 12),
          if (msg.isNotEmpty) smallNote(msg),
          GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotifyHelpScreen())),
            child: Padding(padding: po(t: 10), child: const K('খবর আসছে না বা দেরি হচ্ছে? এখানে চাপুন', s: 14, lh: 22, c: P.brand)),
          ),
        ]),
      );
}
