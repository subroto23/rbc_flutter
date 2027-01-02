import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';
import 'package:rbc_flutter_professional/features/panjika/tools.dart';
import 'package:rbc_flutter_professional/ui/export.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';

const _cats = [
  ('puja', 'পূজা-পার্বণ ও গ্রহণ', Color(0xFFB45309)), ('ekadashi', 'একাদশী ও পারণ', Color(0xFF15803D)), ('moon', 'পূর্ণিমা ও অমাবস্যা', Color(0xFFA16207)), //
  ('marriage', 'বিবাহের দিন ও লগ্ন', Color(0xFFBE123C)), ('vrat', 'ব্রত', Color(0xFF7C3AED)), ('divas', 'দিবস', Color(0xFF0369A1)),
];
const _ranges = [('m1', 'এই মাস', 1), ('m3', 'আগামী ৩ মাস', 3), ('m6', 'আগামী ৬ মাস', 6), ('m12', 'আগামী ১২ মাস', 12), ('year', 'বছর বাছাই', 0), ('custom', 'মাস বাছাই', 0)];

typedef PadMonth = ({int by, int bm, PDay first, PDay last, bool partial, List<(int, List<PadRow>)> secs});
typedef PadRow = ({PDay day, String title, String meta, List<String> lines});

/// আজ থেকে সামনের মাসগুলো
List<(int, int)> _future(Almanac a) => [
      for (var by = a.today.by; by <= a.today.by + 3; by++)
        for (var bm = 0; bm < 12; bm++)
          if (!a.isPast(a.year(by).lastWhere((x) => x.bm == bm))) (by, bm),
    ];

PadMonth padMonth(Almanac a, int by, int bm, Set<String> cats) {
  final ds = a.year(by), month = [for (final x in ds) if (x.bm == bm) x];
  return (
    by: by,
    bm: bm,
    first: month.first,
    last: month.last,
    partial: a.isPast(month.first),
    secs: [
      for (final (ci, c) in _cats.indexed)
        if (cats.contains(c.$1))
          if ([for (final (i, x) in ds.indexed) if (x.bm == bm && !a.isPast(x) && a.inFeed(c.$1, x)) _row(a, c.$1, x, (by: by, i: i))] case final rows when rows.isNotEmpty) (ci, rows),
    ],
  );
}

PadRow _row(Almanac a, String cat, PDay x, Ref r) {
  final it = a.item(cat, r);
  return (
    day: x,
    title: it.title,
    meta: a.metaOf(cat, x),
    lines: cat == 'marriage' ? [for (final w in x.lagnas) '${a.tmOn(x, w.from)} – ${a.tmOn(x, w.to)}, ${rashis[w.rashi]} লগ্ন (${w.quality})'] : [for (final l in it.extra.split('\n')) if (l.isNotEmpty) l],
  );
}

/// ক্লাবের প্যাডে তালিকা নামানো
class DownloadTab extends StatefulWidget {
  const DownloadTab({super.key});

  @override
  State<DownloadTab> createState() => _DownloadTabState();
}

class _DownloadTabState extends State<DownloadTab> {
  static const _store = FlutterSecureStorage(), _key = 'panjika_download';
  final _node = GlobalKey();
  Set<String> cats = {'puja', 'ekadashi', 'moon', 'marriage'};
  String range = 'm3', fmt = 'pdf', id = '';
  int? year;
  final picked = <(int, int)>{};
  DateTime made = DateTime.now();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = jsonDecode(await _store.read(key: _key) ?? '{}');
      if (v is! Map || !mounted) return;
      setState(() {
        final c = {for (final k in (v['cats'] as List? ?? [])) if (_cats.any((x) => x.$1 == k)) '$k'};
        if (c.isNotEmpty) cats = c;
        if (_ranges.any((r) => r.$1 == v['range'] && r.$3 > 0)) range = v['range'] as String;
        if (v['fmt'] == 'png') fmt = 'png';
      });
    } catch (e) {
      debugPrint('panjika download: $e');
    }
  }

  void _set(VoidCallback f) {
    setState(f);
    _store.write(key: _key, value: jsonEncode({'cats': [...cats], 'range': range, 'fmt': fmt})).catchError((Object e) => debugPrint('panjika download: $e'));
  }

  Future<void> _run(String what, String title, String base) async {
    setState(() {
      busy = true;
      made = DateTime.now();
      const abc = '0123456789ABCDEFGHJKLMNPQRSTUVWXYZ';
      final dice = math.Random();
      id = 'RBC-${made.millisecondsSinceEpoch.toRadixString(36).toUpperCase()}-${[for (var i = 0; i < 4; i++) abc[dice.nextInt(abc.length)]].join()}';
    });
    await WidgetsBinding.instance.endOfFrame;
    try {
      await exportShot(what, _node, fileBase: base, title: 'রূপসী বাংলা ক্লাব: পঞ্জিকা $title', page: PageSize.receiptA4);
    } catch (e) {
      notifyError(e, 'ফাইল তৈরি করা যায়নি। কম মাস বেছে আবার চেষ্টা করুন।');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), all = _future(a), years = {for (final m in all) m.$1}.where((y) => y <= a.today.by + 2).toList();
    final by = years.contains(year) ? year! : years.first;
    final months = switch (range) {
      'custom' => [for (final m in all) if (picked.contains(m)) m],
      'year' => [for (final m in all) if (m.$1 == by) m],
      _ => all.take(_ranges.firstWhere((r) => r.$1 == range).$3).toList(),
    };
    final data = cats.isEmpty ? <PadMonth>[] : [for (final (y, m) in months) padMonth(a, y, m, cats)];
    final count = data.fold(0, (n, m) => n + m.secs.fold(0, (k, s) => k + s.$2.length));
    String name((int, int) m) => '${bMonths[m.$2]} ${bnNum(m.$1)}';
    final title = months.isEmpty ? '' : range == 'year' ? '${bnNum(by)} বঙ্গাব্দ' : months.length == 1 ? name(months.first) : '${name(months.first)} – ${name(months.last)}';
    String code((int, int) m) => '${m.$1}-${'${m.$2 + 1}'.padLeft(2, '0')}';
    final base = months.isEmpty ? '' : 'RBC-Panjika-${code(months.first)}${months.length > 1 ? '_to_${code(months.last)}' : ''}';
    final ready = !busy && data.isNotEmpty;

    Widget chip(String text, bool on, VoidCallback? f) => Opacity(
          opacity: f == null ? .4 : 1,
          child: Tap(onTap: f, child: box(K(text, s: 14.5, c: on ? Colors.white : P.ink), bg: on ? P.fill : P.card, bd: on ? P.brand : P.line, r: 99, p: pd(16, 8))),
        );
    return page([
      setCard('কী কী থাকবে', gap: 12, [
        for (final (k, n, c) in _cats)
          Padding(
            padding: po(b: 8),
            child: Tap(
              label: n,
              onTap: () => _set(() => cats.contains(k) ? cats.remove(k) : cats.add(k)),
              child: box(
                hs([box(null, w: 10, h: 10, r: 3, bg: c.withValues(alpha: cats.contains(k) ? 1 : .35)), ex(K(n)), if (cats.contains(k)) const PIcon('tick', size: 17, stroke: 2.2)], gap: 10),
                bg: cats.contains(k) ? lit(0xFFFDF6F2) : null,
                bd: cats.contains(k) ? P.brand : P.line,
                r: 12,
                p: pd(14, 11),
              ),
            ),
          ),
        K('একাদশী আর তিথির নিয়ম আপনার বাছাই করা মত ও সেটিংস অনুযায়ী হবে।', s: 13.5, lh: 21.6, c: P.muted),
      ]),
      setCard('কোন মাসের', gap: 12, [
        wr([
          for (final (k, n, _) in _ranges)
            chip(n, range == k, () => _set(() {
                  range = k;
                  if (k == 'custom' && picked.isEmpty) picked.add(all.first);
                })),
        ], gap: 8),
        if (range == 'year' || range == 'custom') ...[
          gapH(14),
          Dashed(c: P.line, child: const SizedBox(height: 0, width: double.infinity)),
          gapH(14),
          labeled(
            'বছর (বঙ্গাব্দ)',
            Select(
              title: 'বঙ্গাব্দ',
              value: by,
              options: [
                for (final y in years)
                  if ((a.year(y), all.where((m) => m.$1 == y).length) case (final ds, final left))
                    (y, '${bnNum(y)} বঙ্গাব্দ (${gShortMonths[ds.first.m - 1]} ${bnNum(ds.first.y)} – ${gShortMonths[ds.last.m - 1]} ${bnNum(ds.last.y)})${left < 12 ? ' · বাকি ${bnNum(left)} মাস' : ''}'),
              ],
              onChange: (v) => setState(() => year = v),
            ),
          ),
        ],
        if (range == 'custom') ...[
          gapH(12),
          wr([
            for (final (i, n) in bMonths.indexed) chip(n, picked.contains((by, i)), all.contains((by, i)) ? () => setState(() => picked.contains((by, i)) ? picked.remove((by, i)) : picked.add((by, i))) : null),
          ], gap: 8),
          gapH(12),
          Primary('এই বছরের বাকি সব মাস', soft: true, s: 15, r: 12, onTap: () => setState(() => picked.addAll(all.where((m) => m.$1 == by)))),
        ],
      ]),
      setCard('ফরম্যাট', gap: 12, [Seg(value: fmt, options: const [('pdf', 'PDF'), ('png', 'ছবি (PNG)')], onChange: (v) => _set(() => fmt = v))]),
      setCard('ফাইল তৈরি', gap: 8, [
        if (data.isEmpty)
          K(cats.isEmpty ? 'অন্তত একটি বিষয় বাছাই করুন।' : 'অন্তত একটি মাস বাছাই করুন।', lh: 24.8)
        else ...[
          K('*$title* · ${bnNum(months.length)}টি মাস · ${bnNum(count)}টি দিন', lh: 24.8, boldC: P.ink),
          K('সব মাস পর পর · ${fmt == 'pdf' ? 'একটি PDF ফাইল' : 'একটি PNG ছবি'}', s: 13, lh: 20.7, c: P.muted),
        ],
        gapH(14),
        Primary(busy ? 'তৈরি হচ্ছে…' : fmt == 'pdf' ? 'PDF ডাউনলোড করুন' : 'ছবি ডাউনলোড করুন', h: 48, r: 12, s: 16, onTap: ready ? () => _run(fmt, title, base) : null),
        gapH(10),
        Primary('শেয়ার করুন', soft: true, s: 15, r: 12, onTap: ready ? () => _run('share-$fmt', title, base) : null),
        smallNote('প্রতিটি ফাইলে ক্লাবের প্যাড, পুরো পাতায় জলছাপ, তৈরির সময় ও ডকুমেন্ট আইডি লেখা থাকে।'),
      ]),
      if (data.isNotEmpty) ...[
        gapH(6),
        Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .78),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [BoxShadow(color: Color(0x14000000), offset: Offset(0, 1), blurRadius: 3), BoxShadow(color: Color(0x1F28140A), offset: Offset(0, 10), blurRadius: 30)],
          ),
          child: SingleChildScrollView(
            child: FittedBox(
              fit: BoxFit.fitWidth,
              child: Shot(key: _node, child: Pad(months: data, title: title, cats: [for (final c in _cats) if (cats.contains(c.$1)) c.$2], id: id, made: made, almanac: a)),
            ),
          ),
        ),
        Padding(padding: po(t: 8), child: K('প্রিভিউ: ভিতরে স্ক্রল করে পুরোটা দেখুন', s: 13, c: P.muted, align: TextAlign.center)),
      ],
    ]);
  }
}

/// ক্লাবের প্যাড; ওয়েবের ১২৪০ px পাতার ঠিক অর্ধেক মাপে আঁকা, ছবি ওঠে দ্বিগুণ করে।
class Pad extends StatelessWidget {
  const Pad({super.key, required this.months, required this.title, required this.cats, required this.id, required this.made, required this.almanac});

  final List<PadMonth> months;
  final List<String> cats;
  final String title, id;
  final DateTime made;
  final Almanac almanac;

  static const _brand = Color(0xFF3B2FC9), _gold = Color(0xFFF2B134), _ink = Color(0xFF1C1B29), _muted = Color(0xFF6B6880), _line = Color(0xFFE6E3F0);
  static const _logo = 'assets/images/club_logo.jpg';

  static String _span(PDay f, PDay l) => '${bnNum(f.d)} ${gMonths[f.m - 1]}${f.y != l.y ? ' ${bnNum(f.y)}' : ''} – ${bnNum(l.d)} ${gMonths[l.m - 1]} ${bnNum(l.y)}';

  String get _when {
    final t = made.toUtc().add(const Duration(hours: 6)), h = t.hour;
    final part = h < 4 ? 'রাত' : h < 6 ? 'ভোর' : h < 12 ? 'সকাল' : h < 16 ? 'দুপুর' : h < 18 ? 'বিকাল' : h < 20 ? 'সন্ধ্যা' : 'রাত';
    return '${bnNum(t.day)} ${gMonths[t.month - 1]} ${bnNum(t.year)}, $part ${bnNum(h % 12 == 0 ? 12 : h % 12)}:${bnNum('${t.minute}'.padLeft(2, '0'))}';
  }

  @override
  Widget build(BuildContext context) {
    final a = almanac, today = a.day(a.today);
    return SizedBox(
      width: 620,
      child: ColoredBox(
        color: Colors.white,
        child: Stack(children: [
          const Positioned.fill(child: _Marks()),
          vs([
            box(null, h: 7, bg: _brand),
            box(null, h: 2.5, bg: _gold),
            Padding(
              padding: pd(40),
              child: vs([
                gapH(15),
                hs([
                  ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset(_logo, width: 66, height: 66, fit: BoxFit.cover)),
                  ex(vs([const K('রূপসী বাংলা ক্লাব', s: 28, lh: 32, c: _brand), const K('Rupashi Bangla Club (RBC)', s: 11, c: _muted), const K('কাদিরদী, বোয়ালমারী, ফরিদপুর · প্রতিষ্ঠা ২০১৫', s: 10.5, c: _ink)])),
                  vs([const K('rbcweb.site', s: 11.5, c: _brand), const K('rupashi.bangla.club@gmail.com', s: 9.5, c: _muted), const K('সামাজিক উন্নয়নমূলক সংগঠন', s: 9.5, c: _muted)], x: CrossAxisAlignment.end),
                ], gap: 12),
                gapH(14),
                box(null, h: 1.5, bg: _brand),
                gapH(2.5),
                box(null, h: 1, bg: _gold),
                gapH(14),
                K('পঞ্জিকা: ${cats.join(' · ')}', s: 11, c: _muted),
                hs([
                  ex(K(title, s: 23, c: _ink)),
                  vs([
                    K(_span(months.first.first, months.last.last), s: 11.5, c: _ink),
                    if (months.first.partial) K('আজ ${bnNum(today.d)} ${gMonths[today.m - 1]} থেকে, চলে যাওয়া দিন বাদে', s: 9.5, c: _muted),
                  ], x: CrossAxisAlignment.end),
                ], gap: 12),
                gapH(6),
                box(null, h: 1, bg: _line),
                gapH(12),
                for (final m in months) _month(m),
                gapH(12),
                box(null, h: 1, bg: _line),
                gapH(6),
                const K('স্বয়ংক্রিয়ভাবে তৈরি (Auto-generated document)', s: 9.5, c: _ink),
                K('এই তালিকাটি রূপসী বাংলা ক্লাবের পঞ্জিকা থেকে স্বয়ংক্রিয়ভাবে তৈরি, তাই এতে কোনো স্বাক্ষর বা সিলের প্রয়োজন নেই। জ্যোতির্বিজ্ঞানের গণনা অনুযায়ী তৈরি; স্থানীয় প্রথা ও অন্য পঞ্জিকার সাথে সামান্য পার্থক্য হতে পারে।\n'
                    'হিসাব: লোকেশন ${a.place.name} · ${a.rule == 'start' ? 'তিথি যেদিন শুরু' : 'উদয়া তিথি'} · একাদশী: ${ekNames[a.ekMode] == null ? 'সব মত' : '${ekNames[a.ekMode]} মত'} · তৈরির সময়: $_when\n'
                    'ডকুমেন্ট আইডি: ${id.isEmpty ? 'ডাউনলোডের সময় তৈরি হবে' : id}', s: 8.75, lh: 12.5, c: _muted),
                gapH(12),
              ]),
            ),
            box(null, h: 2, bg: _gold),
            box(
              hs([ex(const K('রূপসী বাংলা ক্লাব', s: 10, c: Colors.white)), const K('rbcweb.site', s: 13, c: Colors.white), ex(const K('কাদিরদী, বোয়ালমারী, ফরিদপুর', s: 10, c: Colors.white, align: TextAlign.end))]),
              h: 32,
              bg: _brand,
              p: pd(40),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _month(PadMonth m) {
    final n = m.secs.fold(0, (k, s) => k + s.$2.length);
    return vs([
      box(
        hs([
          box(null, w: 5, h: 35, r: 2.5, bg: _brand),
          ex(Padding(padding: po(l: 9), child: K('${bMonths[m.bm]} ${bnNum(m.by)}', s: 18, c: const Color(0xFF241C8A)))),
          vs([K(_span(m.first, m.last), s: 10, lh: 13, c: _ink), K('${m.partial ? 'আজ থেকে · ' : ''}${bnNum(n)}টি দিন', s: 8.5, lh: 12, c: _muted)], x: CrossAxisAlignment.end),
          const SizedBox(width: 11),
        ]),
        bg: const Color(0xFFEFEDFB),
        r: 7,
        mg: po(t: 7, b: 10),
      ),
      if (m.secs.isEmpty) Padding(padding: pd(14, 12), child: const K('এই মাসে বাছাই করা বিষয়ের কোনো দিন বাকি নেই।', s: 11, c: _muted)),
      for (final (ci, rows) in m.secs) ...[
        Padding(
          padding: po(t: 6, b: 5),
          child: hs([box(null, w: 4, h: 16, r: 2, bg: _cats[ci].$3), K(_cats[ci].$2, s: 13.5, lh: 18, c: _ink), K('${bnNum(rows.length)}টি', s: 9.5, c: _muted)], gap: 7),
        ),
        box(null, h: .75, bg: _line),
        for (final (i, r) in rows.indexed)
          box(
            hs([
              SizedBox(
                width: 128,
                child: vs([K('${bnNum(r.day.bd)} ${bMonths[r.day.bm]}', s: 13.5, lh: 17, c: _brand), K('${bnNum(r.day.d)} ${gShortMonths[r.day.m - 1]} ${bnNum(r.day.y)}, ${weekDays[r.day.wd]}', s: 9.5, lh: 14, c: _muted)], x: left),
              ),
              ex(vs([
                K(r.title, s: 13, lh: 18, c: _ink),
                if (r.meta.isNotEmpty) K(r.meta, s: 10, lh: 15, c: _muted),
                for (final l in r.lines) K('•  $l', s: 10, lh: 15, c: const Color(0xFF2F2A8F)),
              ], x: left)),
            ], x: top),
            bg: i.isOdd ? const Color(0xD9F7F6FC) : null,
            border: const Border(bottom: BorderSide(color: _line, width: .5)),
            p: po(l: 7, r: 5, t: 7, b: 7),
          ),
        gapH(9),
      ],
      gapH(8),
    ]);
  }
}


/// জলছাপ: হালকা লোগো ও তির্যক লেখা
class _Marks extends StatelessWidget {
  const _Marks();

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final h = c.maxHeight;
        return Stack(clipBehavior: Clip.hardEdge, children: [
          for (var y = math.min(h / 2, 550.0); y < h - 118; y += 900)
            Positioned(left: 160, top: y - 150, child: Opacity(opacity: .05, child: ClipRRect(borderRadius: BorderRadius.circular(70), child: Image.asset(Pad._logo, width: 300, height: 300, fit: BoxFit.cover)))),
          Positioned.fill(child: CustomPaint(painter: _Words())),
        ]);
      });
}

class _Words extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final t = TextPainter(text: TextSpan(text: 'রূপসী বাংলা ক্লাব · rbcweb.site', style: ks(15, c: Pad._brand.withValues(alpha: .06))), textDirection: TextDirection.ltr)..layout();
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, size.height / 2)
      ..rotate(-math.pi / 6);
    final r = math.sqrt(size.width * size.width + size.height * size.height) / 2 + 100;
    const cos = .8660254, sin = .5;
    for (var y = -r, k = 0; y < r; y += 95, k++) {
      for (var x = -r + (k % 2) * 155; x < r; x += 310) {
        // পাতার বাইরের লেখা আঁকা হয় না
        final px = x * cos + y * sin, py = -x * sin + y * cos;
        if (px.abs() > size.width / 2 + 320 || py.abs() > size.height / 2 + 320) continue;
        t.paint(canvas, Offset(x, y));
      }
    }
    t.dispose();
  }

  @override
  bool shouldRepaint(_Words old) => false;
}
