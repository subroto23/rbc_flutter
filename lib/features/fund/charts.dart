import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

class Slice {
  const Slice(this.label, this.value, {this.color, this.note = ''});

  final String label, note;
  final double value;
  final Color? color;
}

String _pct(num v, num t) => '${bn(t > 0 ? (v / t * 100).round() : 0)}%';

/// বড় তালিকা: প্রথম n-টি, বাকিগুলো "অন্যান্য"
List<Slice> topN(List<Slice> items, [int n = 6]) {
  final sorted = items.where((x) => x.value > 0).toList()..sort((a, b) => b.value.compareTo(a.value));
  final colors = C.viz;
  final all = sorted.length <= n + 1;
  return [
    for (var i = 0; i < (all ? sorted.length : n); i++) Slice(sorted[i].label, sorted[i].value, color: colors[i % colors.length]),
    if (!all) Slice('অন্যান্য ${bn(sorted.length - n)}টি খাত', sorted.skip(n).fold(0, (t, x) => t + x.value), color: C.vizOther),
  ];
}

/// অংশের ভাগ: ডোনাট ও নিচে তালিকা
class Donut extends StatefulWidget {
  const Donut(this.items, {super.key, this.center = 'মোট', this.size = 168});

  final List<Slice> items;
  final String center;
  final double size;

  @override
  State<Donut> createState() => _DonutState();
}

class _DonutState extends State<Donut> {
  int _hi = -1;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final total = items.fold<double>(0, (t, x) => t + x.value);
    final cur = _hi >= 0 && _hi < items.length ? items[_hi] : null;
    return vs([
      Center(
        child: GestureDetector(
          onTapDown: (d) {
            final r = widget.size / 2, p = d.localPosition - Offset(r, r);
            if (p.distance > r || p.distance < r * .5) return setState(() => _hi = -1);
            var a = math.atan2(p.dy, p.dx) + math.pi / 2;
            if (a < 0) a += math.pi * 2;
            var sum = 0.0;
            for (var i = 0; i < items.length; i++) {
              sum += items[i].value / (total == 0 ? 1 : total) * math.pi * 2;
              if (a <= sum) return setState(() => _hi = _hi == i ? -1 : i);
            }
          },
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: _DonutPainter(items, total, _hi),
              child: Center(
                child: SizedBox(
                  width: widget.size * .58,
                  child: vs([
                    T(cur?.label ?? widget.center, s: 10, lh: 15, c: C.ink.withValues(alpha: .6), align: TextAlign.center, max: 1),
                    T(taka(cur?.value ?? total), s: 14, lh: 20, w: 700, align: TextAlign.center, max: 1),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
      vs([
        for (var i = 0; i < items.length; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _hi = _hi == i ? -1 : i),
            child: box(
              hs([
                box(null, w: 10, h: 10, r: 10, bg: items[i].color),
                ex(T(items[i].label, s: 14, max: 1)),
                T(taka(items[i].value), s: 14, w: 700),
                SizedBox(width: 40, child: T(_pct(items[i].value, total), s: 12, c: C.muted, align: TextAlign.right)),
              ], gap: 8),
              r: 8,
              p: pd(6, 2),
              bg: _hi == i ? C.lineA(.5) : null,
            ),
          ),
      ], gap: 6),
    ], gap: 16);
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.items, this.total, this.hi);

  final List<Slice> items;
  final double total;
  final int hi;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, ring = r * .38;
    final rect = Rect.fromCircle(center: Offset(r, r), radius: r - ring / 2);
    final gap = items.length > 1 ? .012 : 0.0;
    var a = -math.pi / 2;
    for (var i = 0; i < items.length; i++) {
      final sweep = items[i].value / (total == 0 ? 1 : total) * math.pi * 2;
      canvas.drawArc(
        rect,
        a + gap,
        math.max(0, sweep - gap * 2),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ring
          ..color = (items[i].color ?? C.brand).withValues(alpha: hi < 0 || hi == i ? 1 : .35),
      );
      a += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}

/// ক্রম অনুযায়ী আনুভূমিক বার
class RankBars extends StatelessWidget {
  const RankBars(this.items, {super.key, this.total, this.pct = true});

  final List<Slice> items;
  final double? total;
  final bool pct;

  @override
  Widget build(BuildContext context) {
    final max = items.fold<double>(1, (m, x) => math.max(m, x.value));
    final sum = total ?? items.fold<double>(0, (t, x) => t + x.value);
    return vs([
      for (var i = 0; i < items.length; i++)
        vs([
          Padding(
            padding: po(b: 4),
            child: hs([
              SizedBox(width: 20, child: T(bn(i + 1), s: 12, c: C.muted)),
              ex(T(items[i].label, s: 14, w: 500, max: 1)),
              T(taka(items[i].value), s: 14, w: 700),
              if (pct) SizedBox(width: 40, child: T(_pct(items[i].value, sum), s: 12, c: C.muted, align: TextAlign.right)),
            ], gap: 8, x: base),
          ),
          Padding(padding: po(l: 28), child: Bar(items[i].value, max, c: items[i].color ?? C.viz[0], track: C.lineA(.55), min: .02)),
          if (items[i].note.isNotEmpty) Padding(padding: po(l: 28, t: 2), child: T(items[i].note, s: 11, c: C.muted)),
        ]),
    ], gap: 10);
  }
}

/// দিনে দিনে মোট আয় ও মোট ব্যয়: আঙুল রাখলে সেই দিনের হিসাব
class TrendChart extends StatefulWidget {
  const TrendChart({super.key, required this.daily, this.opening = 0});

  final List<J> daily;
  final double opening;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int _hover = -1;

  @override
  Widget build(BuildContext context) {
    var inc = widget.opening, exp = 0.0;
    final pts = <({String date, double inc, double ex, double dIn, double dEx})>[
      for (final d in widget.daily)
        (date: str(d['date']), inc: inc += numOf(d['income']), ex: exp += numOf(d['expense']), dIn: numOf(d['income']), dEx: numOf(d['expense'])),
    ];
    if (pts.isEmpty) return const SizedBox.shrink();
    final incLabel = 'মোট আয়${widget.opening != 0 ? ' (শুরুর জমাসহ)' : ''}';
    if (pts.length == 1) {
      final p = pts.first;
      return vs([
        T('এখন পর্যন্ত শুধু ${dateBn(p.date, Df.dML)} তারিখের লেনদেন আছে; আরও দিনের হিসাব এলে এখানে রেখাচিত্র দেখা যাবে।', s: 12, c: C.muted),
        RankBars([Slice(incLabel, p.inc, color: C.vizIn), Slice('মোট ব্যয়', p.ex, color: C.vizOut)], pct: false),
      ], gap: 12);
    }
    final on = _hover >= 0 && _hover < pts.length;
    final h = on ? pts[_hover] : pts.last;
    Widget key(Color c, String l) => hs([box(null, w: 16, h: 2, r: 2, bg: c), T(l, s: 12)], gap: 6, min: true);
    return vs([
      wr([
        key(C.vizIn, incLabel),
        key(C.vizOut, 'মোট ব্যয়'),
        TR([sp('${dateBn(h.date, Df.dML)}: আয় '), b(taka(h.inc), c: C.ink), sp(' · ব্যয় '), b(taka(h.ex), c: C.ink)], s: 12, c: C.muted),
      ], gap: 16, run: 4),
      gapH(8),
      LayoutBuilder(
        builder: (_, box) {
          void move(Offset p) => setState(() => _hover = ((p.dx / box.maxWidth) * (pts.length - 1)).round().clamp(0, pts.length - 1));
          return GestureDetector(
            onTapDown: (d) => move(d.localPosition),
            onHorizontalDragUpdate: (d) => move(d.localPosition),
            child: CustomPaint(
              size: Size(box.maxWidth, box.maxWidth * 220 / 640),
              painter: _TrendPainter([for (final p in pts) (p.date, p.inc, p.ex)], on ? _hover : -1),
            ),
          );
        },
      ),
      if (on && (h.dIn > 0 || h.dEx > 0)) Padding(padding: po(t: 4), child: T('সেদিন আয় ${taka(h.dIn)} · ব্যয় ${taka(h.dEx)}', s: 12, c: C.muted, align: TextAlign.center)),
    ]);
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.pts, this.hover);

  final List<(String, double, double)> pts;
  final int hover;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 640.0, h = 220.0, l = 8.0, t = 14.0, bottom = 26.0;
    canvas.scale(size.width / w);
    final top = pts.fold<double>(1, (m, p) => math.max(m, math.max(p.$2, p.$3)));
    final max = top * 1.08;
    double x(int i) => l + i / (pts.length - 1) * (w - l * 2);
    double y(double v) => t + (1 - v / max) * (h - t - bottom);
    void text(String s, double px, double py, double align, double a) {
      final tp = TextPainter(text: TextSpan(text: s, style: ts(10, lh: 14, c: C.ink.withValues(alpha: a))), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(px - tp.width * align, py - 11));
    }

    final grid = Paint()
      ..color = C.line
      ..strokeWidth = 1;
    for (final f in const [.25, .5, .75, 1.0]) {
      final v = top * f;
      for (var gx = l; gx < w - l; gx += 7) {
        canvas.drawLine(Offset(gx, y(v)), Offset(math.min(gx + 3, w - l), y(v)), grid);
      }
      text(taka(v), w - l, y(v) - 4, 1, .5);
    }
    Path line(double Function((String, double, double)) pick) {
      final p = Path();
      for (var i = 0; i < pts.length; i++) {
        i == 0 ? p.moveTo(x(i), y(pick(pts[i]))) : p.lineTo(x(i), y(pick(pts[i])));
      }
      return p;
    }

    for (final (pick, color) in [(((String, double, double) p) => p.$2, C.vizIn), (((String, double, double) p) => p.$3, C.vizOut)]) {
      final path = line(pick);
      canvas
        ..drawPath(Path.from(path)..lineTo(x(pts.length - 1), y(0))..lineTo(x(0), y(0))..close(), Paint()..color = color.withValues(alpha: .08))
        ..drawPath(path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round
          ..color = color);
      if (hover >= 0) {
        final c = Offset(x(hover), y(pick(pts[hover])));
        canvas
          ..drawCircle(c, 5.5, Paint()..color = C.surface)
          ..drawCircle(c, 3.5, Paint()..color = color);
      }
    }
    final every = math.max(1, (pts.length / 7).ceil());
    for (var i = 0; i < pts.length; i++) {
      final last = i == pts.length - 1;
      if (i % every == 0 || last) text(dateBn(pts[i].$1), x(i), h - 8, i == 0 ? 0 : last ? 1 : .5, .55);
    }
    if (hover >= 0) canvas.drawLine(Offset(x(hover), t), Offset(x(hover), y(0)), Paint()..color = C.ink.withValues(alpha: .25));
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}

/// কার হাতে কত: ঋণাত্মক হলে নিজের পকেট থেকে বেশি খরচ
class HolderBars extends StatelessWidget {
  const HolderBars(this.holders, {super.key});

  final List<J> holders;

  @override
  Widget build(BuildContext context) {
    final max = holders.fold<double>(1, (m, h) => math.max(m, numOf(h['balance']).abs()));
    final neg = holders.any((h) => numOf(h['balance']) < 0);
    return vs([
      for (final h in holders)
        () {
          final v = numOf(h['balance']);
          final w = math.max(.015, v.abs() / max * (neg ? .5 : 1));
          return vs([
            Padding(
              padding: po(b: 4),
              child: hs([ex(T(str(h['name']), s: 14, w: 500, max: 1)), T(signedTaka(v), s: 14, w: 700, c: v < 0 ? tw('rose', 600) : null)], gap: 8, x: base),
            ),
            LayoutBuilder(
              builder: (_, c) => SizedBox(
                height: 8,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    box(null, w: c.maxWidth, h: 8, r: 8, bg: C.lineA(.5)),
                    if (neg) Positioned(left: c.maxWidth / 2, top: -3, bottom: -3, width: 1, child: ColoredBox(color: C.ink.withValues(alpha: .3))),
                    Positioned(
                      left: !neg ? 0 : v < 0 ? c.maxWidth * (.5 - w) : c.maxWidth / 2,
                      width: c.maxWidth * w,
                      top: 0,
                      bottom: 0,
                      child: box(null, r: 8, bg: v < 0 ? C.vizOut : C.viz[0]),
                    ),
                  ],
                ),
              ),
            ),
          ]);
        }(),
    ], gap: 8);
  }
}
