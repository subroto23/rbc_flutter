import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/home/day/day_theme.dart';

/// দিনের দৃশ্য, কোডে আঁকা (কোনো ছবি নামাতে হয় না, ইন্টারনেট ছাড়াও চলে)।
class DayScene extends StatefulWidget {
  const DayScene({super.key, required this.theme});

  final DayTheme theme;

  @override
  State<DayScene> createState() => _DaySceneState();
}

class _DaySceneState extends State<DayScene> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60))..addListener(_tick);

  /// ব্যাটারি বাঁচাতে সেকেন্ডে ২৪ বারের বেশি আঁকা হয় না
  final _frame = ValueNotifier(0.0);
  void _tick() => _frame.value = (_clock.value * 60 * 24).floor() / (60 * 24);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _clock.stop() : _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: ScenePainter(widget.theme, _frame), size: Size.infinite));
}

/// উপর থেকে নিচে আকাশের রং
List<Color> skyColors(DayTheme t) {
  switch (t.scene) {
    case Scene.eid:
      return const [Color(0xFF06281F), Color(0xFF0B4A39), Color(0xFF13795B)];
    case Scene.boishakh:
      return const [Color(0xFF9E1B1B), Color(0xFFCE2F24), Color(0xFFF08A3C)];
    case Scene.newYear:
      return const [Color(0xFF0A1033), Color(0xFF1F2366), Color(0xFF53308F)];
    case Scene.flag:
      return const [Color(0xFF00382A), Color(0xFF00573F), Color(0xFF006A4E)];
    case Scene.shaheed:
      return const [Color(0xFF0D0F12), Color(0xFF24282E), Color(0xFF454B54)];
    case Scene.christmas:
      return const [Color(0xFF0B1E3A), Color(0xFF14406B), Color(0xFF2E6E8E)];
    case Scene.durga:
      return const [Color(0xFF1D5FA8), Color(0xFF4C97D6), Color(0xFFE9A15B)];
    case Scene.diwali:
      return const [Color(0xFF0B0720), Color(0xFF241046), Color(0xFF53205C)];
    case Scene.saraswati:
      return const [Color(0xFFB9770E), Color(0xFFE0A21B), Color(0xFFF3C94F)];
    case Scene.dol:
      return const [Color(0xFF6A1B9A), Color(0xFFC2377D), Color(0xFFF08A4B)];
    case Scene.lakshmi:
      return const [Color(0xFF12163F), Color(0xFF2E2F74), Color(0xFF7A4E9C)];
    case Scene.rath:
      return const [Color(0xFF7B2D12), Color(0xFFC55A11), Color(0xFFF1A340)];
    case Scene.puja:
      return const [Color(0xFF5B0F1C), Color(0xFF96232C), Color(0xFFDB6B2F)];
    case Scene.sky:
      return _timeColors(t.sunAt);
  }
}

const _stops = <(double, List<Color>)>[
  (0, [Color(0xFF3E5C94), Color(0xFFD98B72), Color(0xFFFFC37A)]),
  (.12, [Color(0xFF3F8FD0), Color(0xFF8CC5E8), Color(0xFFFBE3B0)]),
  (.5, [Color(0xFF1F7FD1), Color(0xFF5BB0EC), Color(0xFFBFE4F8)]),
  (.85, [Color(0xFF3B78B8), Color(0xFF9DBBD0), Color(0xFFFAD08A)]),
  (1, [Color(0xFF38396F), Color(0xFFC0566A), Color(0xFFFF9A4D)]),
  (1.07, [Color(0xFF161B46), Color(0xFF4B3A72), Color(0xFFA0567A)]),
  (1.16, [Color(0xFF070D26), Color(0xFF111D47), Color(0xFF243568)]),
  (1.86, [Color(0xFF070D26), Color(0xFF111D47), Color(0xFF243568)]),
  (1.95, [Color(0xFF1B2857), Color(0xFF5A4A82), Color(0xFFC0757E)]),
  (2, [Color(0xFF3E5C94), Color(0xFFD98B72), Color(0xFFFFC37A)]),
];

List<Color> _timeColors(double at) {
  final i = _stops.lastIndexWhere((s) => s.$1 <= at).clamp(0, _stops.length - 2);
  final a = _stops[i], b = _stops[i + 1], k = ((at - a.$1) / (b.$1 - a.$1)).clamp(0.0, 1.0);
  return [for (var j = 0; j < 3; j++) Color.lerp(a.$2[j], b.$2[j], k)!];
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.theme, this.clock) : super(repaint: clock);

  final DayTheme theme;
  final ValueListenable<double> clock;

  late Canvas c;
  late double w, h, t;

  /// মাটির রেখা
  double get ground => h * .86;

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    w = size.width;
    h = size.height;
    t = clock.value * 60;
    c.save();
    c.clipRect(Offset.zero & size);
    c.drawRect(Offset.zero & size, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: skyColors(theme)).createShader(Offset.zero & size));
    switch (theme.scene) {
      case Scene.sky:
        _sky();
      case Scene.eid:
        _stars(40);
        _crescent(Offset(w * .8, h * .26), h * .15);
        _lantern(w * .1, h * .2, 0);
        _lantern(w * .58, h * .13, 1);
        _lantern(w * .95, h * .36, 2);
        _mosque();
      case Scene.boishakh:
        _disc(Offset(w * .78, h * .36), h * .2, const Color(0xFFFFD24A));
        _sunFace(Offset(w * .78, h * .36), h * .2);
        _bunting();
        _alpona(Offset(w * .12, h * .98), h * .3, Colors.white24);
        _village(const Color(0xFF5E1210));
      case Scene.newYear:
        _stars(30);
        _fireworks();
        _village(const Color(0xFF060A22));
      case Scene.flag:
        _flag();
        _village(const Color(0xFF00241A));
      case Scene.shaheed:
        _shaheed();
      case Scene.christmas:
        _stars(24);
        _snow();
        _trees();
      case Scene.durga:
        _clouds(.9);
        _trishul();
        _kash();
        _garland();
      case Scene.diwali:
        _stars(36);
        _fireworks();
        _diyas(7);
      case Scene.saraswati:
        _garland();
        _alpona(Offset(w * .8, h * .46), h * .27, Colors.white38);
        _lotus(Offset(w * .8, h * .5), h * .16, Colors.white);
        _village(const Color(0xFF6B4307));
      case Scene.dol:
        _powder();
        _village(const Color(0xFF45105E));
      case Scene.lakshmi:
        _stars(26);
        _moon(Offset(w * .79, h * .28), h * .13, 15);
        _lotus(Offset(w * .79, h * .7), h * .13, const Color(0xFFF7B3CF));
        _diyas(5);
      case Scene.rath:
        _garland();
        _rath();
      case Scene.puja:
        _garland();
        _alpona(Offset(w * .8, h * .44), h * .28, const Color(0x55FFE2A8));
        _temple();
        _diyas(5);
    }
    // উপরের লেখা পড়ার সুবিধায় বাঁ দিকে ছায়া
    c.drawRect(Offset.zero & size, Paint()..shader = const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0x80000000), Color(0x40000000), Color(0x00000000)]).createShader(Offset.zero & size));
    c.restore();
  }

  double _rnd(int i) => (math.sin(i * 127.1 + 311.7) * 43758.5453).abs() % 1;
  Paint _fill(Color x) => Paint()..color = x;
  Paint _line(Color x, double s) => Paint()
    ..color = x
    ..style = PaintingStyle.stroke
    ..strokeWidth = s
    ..strokeCap = StrokeCap.round;

  void _disc(Offset o, double r, Color x) {
    c.drawCircle(o, r * 2.6, Paint()..shader = RadialGradient(colors: [x.withValues(alpha: .55), x.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r * 2.6)));
    c.drawCircle(o, r, _fill(x));
  }

  // ---------- আকাশ ----------
  void _sky() {
    final at = theme.sunAt, dark = at > 1.1 && at < 1.93;
    Offset arc(double k) => Offset(w * (.1 + .8 * k), ground - math.sin(k * math.pi) * h * .64 + h * .02);
    if (at > 1.04 && at < 1.97) _stars(dark ? 46 : 16);
    if (at <= 1.04 || at > 1.97) {
      final k = at > 1.5 ? at - 2 : at, low = math.sin(k.clamp(0, 1) * math.pi);
      _disc(arc(k), h * .1, Color.lerp(const Color(0xFFFF7A3D), const Color(0xFFFFE27A), (low * 1.6).clamp(0, 1))!);
    } else {
      _moon(Offset(w * (.28 + .6 * (at - 1)), h * .27), h * .1, theme.moonAge);
    }
    if (!dark) {
      _clouds(at > 1 ? .25 : .8);
      _birds();
    }
    final green = Color.lerp(const Color(0xFF1F5A3A), const Color(0xFF071A1C), at <= 1 ? (at < .08 || at > .92 ? .5 : 0) : 1)!;
    _hills(Color.lerp(green, skyColors(theme)[2], .35)!);
    _river();
    _village(green, lights: dark || at > 1);
  }

  void _stars(int n) {
    for (var i = 0; i < n; i++) {
      final a = .35 + .6 * (.5 + .5 * math.sin(t * (1 + _rnd(i + 90) * 1.5).roundToDouble() * math.pi / 5 + i));
      c.drawCircle(Offset(_rnd(i) * w, _rnd(i + 40) * h * .66), .6 + _rnd(i + 7) * 1.1, _fill(Colors.white.withValues(alpha: a)));
    }
  }

  void _moon(Offset o, double r, double age) {
    _disc(o, r * .98, const Color(0xFFF7F0D0).withValues(alpha: .25));
    final k = math.cos(age * 12 * math.pi / 180), right = age < 15;
    final p = Path()..moveTo(o.dx, o.dy - r);
    p.arcToPoint(Offset(o.dx, o.dy + r), radius: Radius.circular(r), clockwise: right);
    p.arcToPoint(Offset(o.dx, o.dy - r), radius: Radius.elliptical(math.max(.01, k.abs() * r), r), clockwise: right ? k < 0 : k > 0);
    c.drawPath(p, _fill(const Color(0xFFFFF6D6)));
  }

  void _crescent(Offset o, double r) {
    _disc(o, r * .9, const Color(0x33FFE9A8));
    c.drawPath(
      Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: o, radius: r)), Path()..addOval(Rect.fromCircle(center: o + Offset(r * .42, -r * .18), radius: r * .84))),
      _fill(const Color(0xFFFFE08A)),
    );
    _star(o + Offset(r * .55, -r * .1), r * .24, const Color(0xFFFFF3C4));
  }

  void _star(Offset o, double r, Color x) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5, q = o + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * .42);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    c.drawPath(p..close(), _fill(x));
  }

  void _clouds(double alpha) {
    for (var i = 0; i < 4; i++) {
      final x = ((_rnd(i + 3) + t / 60) % 1) * (w + 140) - 70, y = h * (.12 + .11 * i), s = 12 + _rnd(i + 20) * 9, p = _fill(Colors.white.withValues(alpha: alpha * (.55 + .1 * (i % 3))));
      c.drawCircle(Offset(x, y), s, p);
      c.drawCircle(Offset(x + s * 1.1, y - s * .45), s * 1.2, p);
      c.drawCircle(Offset(x + s * 2.3, y), s * .9, p);
      c.drawRRect(RRect.fromLTRBR(x - s * .8, y, x + s * 3, y + s * .95, Radius.circular(s)), p);
    }
  }

  void _birds() {
    for (var i = 0; i < 4; i++) {
      final x = ((_rnd(i + 60) + t / 30) % 1) * (w + 60) - 30, y = h * (.3 + .05 * i) + math.sin(t * math.pi / 3 + i) * 3, f = 3 + 2 * math.sin(t * math.pi * 2 + i);
      c.drawPath(Path()..moveTo(x - 7, y - f)..quadraticBezierTo(x - 3, y - 2, x, y)..quadraticBezierTo(x + 3, y - 2, x + 7, y - f), _line(const Color(0xB3182433), 1.5));
    }
  }

  // ---------- গ্রাম ----------
  /// দূরের গাছের সারি
  void _hills(Color x) {
    for (var i = 0; i < 30; i++) {
      final r = h * (.03 + .035 * _rnd(i + 300));
      c.drawCircle(Offset(w * (i + _rnd(i + 330)) / 30, ground - r * .5), r * 1.3, _fill(x));
    }
    c.drawRect(Rect.fromLTRB(0, ground - h * .03, w, ground + h * .02), _fill(x));
  }

  void _river() {
    final y = ground + h * .01;
    c.drawRect(Rect.fromLTRB(0, y, w, h), Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [skyColors(theme)[2], skyColors(theme)[1]]).createShader(Rect.fromLTRB(0, y, w, h)));
    for (var i = 0; i < 12; i++) {
      final x = _rnd(i + 200) * w + math.sin(t * math.pi / 5 + i) * 6;
      c.drawLine(Offset(x, y + 4 + _rnd(i + 230) * (h - y - 5)), Offset(x + 12, y + 4 + _rnd(i + 230) * (h - y - 5)), _line(Colors.white30, 1));
    }
    final x = w * .36 + math.sin(t * math.pi / 30) * w * .07, by = y + h * .065 + math.sin(t * math.pi / 2) * 1;
    c.drawPath(Path()..moveTo(x - 26, by - 7)..quadraticBezierTo(x, by + 9, x + 26, by - 7)..quadraticBezierTo(x, by + 1, x - 26, by - 7), _fill(const Color(0xFF241A14)));
    c.drawPath(Path()..moveTo(x - 9, by - 2)..quadraticBezierTo(x, by - 15, x + 9, by - 2)..close(), _fill(const Color(0xFF6B4A2B)));
  }

  void _village(Color x, {bool lights = false}) {
    final p = _fill(x), river = theme.scene == Scene.sky;
    if (!river) c.drawRect(Rect.fromLTRB(0, ground + 2, w, h), p);
    // ডানে ডাঙা: কুঁড়েঘর ও গাছ
    c.drawPath(Path()..moveTo(w * .58, h)..quadraticBezierTo(w * .66, ground - h * .02, w, ground - h * .03)..lineTo(w, h)..close(), p);
    for (final (hx, s) in [(.74, 1.0), (.87, .8)]) {
      final bx = w * hx, by = ground + 3, k = h * .085 * s;
      c.drawRect(Rect.fromLTRB(bx - k, by - k * 1.1, bx + k, by), p);
      c.drawPath(Path()..moveTo(bx - k * 1.5, by - k)..quadraticBezierTo(bx, by - k * 2.7, bx + k * 1.5, by - k)..close(), p);
      if (lights) c.drawRect(Rect.fromLTWH(bx - k * .25, by - k * .8, k * .5, k * .5), _fill(const Color(0xFFFFC857).withValues(alpha: .8 + .15 * math.sin(t * math.pi))));
    }
    _palm(w * .95, ground + 2, h * .36, x);
    _palm(w * .65, ground + 4, h * .24, x);
    _palm(w * .03, ground + 6, h * .3, x);
  }

  void _palm(double x, double y, double s, Color col) {
    final sway = math.sin(t * math.pi / 5 + x) * 2, top = Offset(x + s * .08 + sway, y - s);
    c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x + s * .02, y - s * .5, top.dx, top.dy), _line(col, math.max(2, s * .05)));
    for (var i = 0; i < 7; i++) {
      final a = math.pi * (.98 + i * .175), e = top + Offset(math.cos(a) * s * .36, math.sin(a) * s * .2 + s * .1);
      c.drawPath(Path()..moveTo(top.dx, top.dy)..quadraticBezierTo((top.dx + e.dx) / 2, math.min(top.dy, e.dy) - s * .08, e.dx, e.dy), _line(col, math.max(1.6, s * .035)));
    }
  }

  // ---------- উৎসবের সাজ ----------
  void _lantern(double x, double len, int i) {
    final a = math.sin(t * math.pi / 3 + i) * .06, s = h * .05;
    c.save();
    c.translate(x, 0);
    c.rotate(a);
    c.drawLine(Offset.zero, Offset(0, len), _line(const Color(0xFFD9A441), 1.2));
    c.translate(0, len);
    _disc(Offset(0, s * 1.3), s * .8, const Color(0x66FFC857));
    c.drawPath(Path()..moveTo(-s * .5, s * .3)..lineTo(0, -s * .2)..lineTo(s * .5, s * .3)..close(), _fill(const Color(0xFFD9A441)));
    c.drawPath(Path()..moveTo(-s * .55, s * .3)..lineTo(s * .55, s * .3)..lineTo(s * .8, s * 1.3)..lineTo(s * .45, s * 2.3)..lineTo(-s * .45, s * 2.3)..lineTo(-s * .8, s * 1.3)..close(), _fill(const Color(0xFFFFD779)));
    for (final k in [-.4, 0.0, .4]) {
      c.drawLine(Offset(k * s, s * .3), Offset(k * s, s * 2.3), _line(const Color(0xFFB97A1E), 1));
    }
    c.drawRect(Rect.fromLTRB(-s * .5, s * 2.3, s * .5, s * 2.5), _fill(const Color(0xFFD9A441)));
    c.restore();
  }

  void _mosque() {
    const x = Color(0xFF031A14);
    final p = _fill(x);
    void dome(double cx, double base, double r) {
      c.drawPath(Path()..moveTo(cx - r, base)..cubicTo(cx - r * 1.35, base - r * 1.1, cx - r * .3, base - r * 1.25, cx, base - r * 1.9)..cubicTo(cx + r * .3, base - r * 1.25, cx + r * 1.35, base - r * 1.1, cx + r, base)..close(), p);
      c.drawLine(Offset(cx, base - r * 1.8), Offset(cx, base - r * 2.3), _line(x, 1.5));
    }

    final y = ground - h * .1;
    c.drawRect(Rect.fromLTRB(w * .52, y, w * .98, h), p);
    c.drawRect(Rect.fromLTRB(0, ground + 2, w, h), p);
    dome(w * .75, y, h * .105);
    dome(w * .63, y, h * .06);
    dome(w * .87, y, h * .06);
    for (final mx in [.52, .98]) {
      c.drawRect(Rect.fromLTRB(w * mx - 4, y - h * .2, w * mx + 4, h), p);
      dome(w * mx, y - h * .2, 7);
    }
    for (final dx in [.63, .75, .87]) {
      final k = h * .035;
      c.drawPath(Path()..moveTo(w * dx - k, ground + 2)..lineTo(w * dx - k, ground - k)..quadraticBezierTo(w * dx, ground - k * 2.8, w * dx + k, ground - k)..lineTo(w * dx + k, ground + 2)..close(), _fill(const Color(0xFFFFD27A).withValues(alpha: .75)));
    }
  }

  void _sunFace(Offset o, double r) {
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8 + t * math.pi / 30, d = Offset(math.cos(a), math.sin(a)), n = Offset(-d.dy, d.dx);
      final e = o + d * r * 1.42, b1 = o + d * r * 1.06 + n * r * .15, b2 = o + d * r * 1.06 - n * r * .15;
      c.drawPath(Path()..moveTo(b1.dx, b1.dy)..lineTo(e.dx, e.dy)..lineTo(b2.dx, b2.dy)..close(), _fill(i.isEven ? const Color(0xFFFFE9A6) : Colors.white));
    }
    c.drawCircle(o, r, _line(const Color(0xFF9E1B1B), 3));
    c.drawCircle(o, r * .84, _line(Colors.white, 2));
    for (final s in [-1, 1]) {
      c.drawOval(Rect.fromCenter(center: o + Offset(s * r * .34, -r * .14), width: r * .4, height: r * .25), _fill(Colors.white));
      c.drawCircle(o + Offset(s * r * .34, -r * .14), r * .09, _fill(const Color(0xFF2B0B0B)));
      c.drawArc(Rect.fromCenter(center: o + Offset(s * r * .34, -r * .24), width: r * .5, height: r * .36), math.pi * 1.1, math.pi * .8, false, _line(const Color(0xFF2B0B0B), 2));
    }
    c.drawArc(Rect.fromCenter(center: o + Offset(0, r * .22), width: r * .8, height: r * .5), .3, math.pi - .6, false, _line(const Color(0xFF9E1B1B), 3));
    c.drawCircle(o + Offset(0, -r * .48), r * .09, _fill(const Color(0xFF9E1B1B)));
  }

  void _bunting() {
    const cols = [Colors.white, Color(0xFFFFD24A), Color(0xFF1FA67A), Color(0xFFFF7043)];
    for (var i = 0; i < 14; i++) {
      final x0 = w * i / 14, x1 = w * (i + 1) / 14;
      double y(double x) => 4 + math.sin((x / w) * math.pi * 2).abs() * h * .07;
      c.drawPath(Path()..moveTo(x0, y(x0))..lineTo(x1, y(x1))..lineTo((x0 + x1) / 2 + math.sin(t * math.pi / 2 + i) * 2, y((x0 + x1) / 2) + h * .06)..close(), _fill(cols[i % 4]));
    }
  }

  void _garland() {
    for (var k = 0; k < 3; k++) {
      for (var i = 0; i <= 16; i++) {
        final u = i / 16, x = w * (k + u) / 3, y = 2 + math.sin(u * math.pi) * h * .1 + math.sin(t * math.pi / 3 + k) * 1.2;
        c.drawCircle(Offset(x, y), h * .018, _fill(i.isEven ? const Color(0xFFFFA726) : const Color(0xFFFFD54F)));
      }
      if (k > 0) {
        for (var i = 0; i < 6; i++) {
          c.drawCircle(Offset(w * k / 3 + math.sin(t * math.pi / 3 + k) * i * .5, 4 + i * h * .032), h * .016, _fill(i.isEven ? const Color(0xFFFF8F00) : Colors.white));
        }
      }
    }
  }

  void _alpona(Offset o, double r, Color x) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * math.pi / 30);
    for (final (n, q) in [(16, 1.0), (12, .7), (8, .42)]) {
      c.drawCircle(Offset.zero, r * q, _line(x, 1.4));
      for (var i = 0; i < n; i++) {
        c.save();
        c.rotate(i * 2 * math.pi / n);
        final a = r * q;
        c.drawPath(Path()..moveTo(a * .78, 0)..quadraticBezierTo(a * .9, a * .12, a, 0)..quadraticBezierTo(a * .9, -a * .12, a * .78, 0), _fill(x));
        c.restore();
      }
    }
    c.restore();
  }

  void _lotus(Offset o, double r, Color x) {
    for (final (n, len, a) in [(7, 1.25, .55), (5, 1.05, .8), (3, .85, 1.0)]) {
      for (var i = 0; i < n; i++) {
        c.save();
        c.translate(o.dx, o.dy + r * .5);
        c.rotate((i - (n - 1) / 2) * (2.3 / n));
        c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(-r * .42, -r * len * .6, 0, -r * len)..quadraticBezierTo(r * .42, -r * len * .6, 0, 0), _fill(Color.lerp(const Color(0xFFE88FB4), x, a)!));
        c.restore();
      }
    }
    c.drawOval(Rect.fromCenter(center: o + Offset(0, r * .58), width: r * 2.1, height: r * .3), _fill(const Color(0xAA2F7D4F)));
  }

  void _diyas(int n) {
    c.drawRect(Rect.fromLTRB(0, ground + h * .05, w, h), _fill(const Color(0x66000000)));
    for (var i = 0; i < n; i++) {
      final x = w * (i + .5) / n, y = ground + h * .035, s = h * .045, f = 1 + .12 * math.sin(t * math.pi * 3 + i * 1.7), lean = math.sin(t * math.pi * 1.5 + i) * s * .12;
      _disc(Offset(x, y - s * .9), s * .5, const Color(0x55FFB74D));
      c.drawPath(Path()..moveTo(x, y - s * .15)..quadraticBezierTo(x - s * .5, y - s * .8, x + lean, y - s * 1.9 * f)..quadraticBezierTo(x + s * .5, y - s * .8, x, y - s * .15), _fill(const Color(0xFFFFC23D)));
      c.drawPath(Path()..moveTo(x, y - s * .15)..quadraticBezierTo(x - s * .22, y - s * .6, x + lean * .6, y - s * 1.1 * f)..quadraticBezierTo(x + s * .22, y - s * .6, x, y - s * .15), _fill(const Color(0xFFFFF4C2)));
      c.drawPath(Path()..moveTo(x - s * 1.15, y - s * .2)..quadraticBezierTo(x, y + s * 1.5, x + s * 1.15, y - s * .2)..close(), _fill(const Color(0xFFB65A22)));
      c.drawLine(Offset(x - s * 1.1, y - s * .18), Offset(x + s * 1.1, y - s * .18), _line(const Color(0xFFE08B45), 1.6));
    }
  }

  void _temple() {
    final p = _fill(const Color(0xFF35070F)), x = w * .8, y = ground + 2, s = h * .3;
    c.drawRect(Rect.fromLTRB(0, y, w, h), p);
    void spire(double cx, double base, double k) {
      c.drawPath(Path()..moveTo(cx - k * .5, base)..lineTo(cx - k * .5, base - k * .5)..quadraticBezierTo(cx - k * .42, base - k * 1.2, cx, base - k * 1.5)..quadraticBezierTo(cx + k * .42, base - k * 1.2, cx + k * .5, base - k * .5)..lineTo(cx + k * .5, base)..close(), p);
      c.drawLine(Offset(cx, base - k * 1.45), Offset(cx, base - k * 1.75), _line(const Color(0xFFFFC857), 1.6));
      c.drawPath(Path()..moveTo(cx, base - k * 1.75)..lineTo(cx + k * .2, base - k * 1.68 + math.sin(t * math.pi) * .6)..lineTo(cx, base - k * 1.6)..close(), _fill(const Color(0xFFFF8F00)));
    }

    spire(x, y, s);
    spire(x - s * .68, y, s * .55);
    spire(x + s * .68, y, s * .55);
    c.drawPath(Path()..moveTo(x - s * .16, y)..lineTo(x - s * .16, y - s * .3)..quadraticBezierTo(x, y - s * .55, x + s * .16, y - s * .3)..lineTo(x + s * .16, y)..close(), _fill(const Color(0xFFFFC857).withValues(alpha: .8 + .15 * math.sin(t * math.pi * 2))));
  }

  void _rath() {
    final x = w * .76 + math.sin(t * math.pi / 15) * w * .03, y = ground + 2, s = h * .15;
    c.drawRect(Rect.fromLTRB(0, y, w, h), _fill(const Color(0xFF4A1A08)));
    for (final (i, k) in [1.0, .74, .48].indexed) {
      final by = y - s * .45 - i * s * .72;
      c.drawRect(Rect.fromLTRB(x - s * k, by - s * .55, x + s * k, by), _fill(i.isEven ? const Color(0xFFD32F2F) : const Color(0xFFFFC107)));
      c.drawRect(Rect.fromLTRB(x - s * k * 1.15, by - s * .72, x + s * k * 1.15, by - s * .55), _fill(const Color(0xFFFFE082)));
    }
    final top = y - s * 2.6;
    c.drawPath(Path()..moveTo(x - s * .5, top)..lineTo(x, top - s * .8)..lineTo(x + s * .5, top)..close(), _fill(const Color(0xFFD32F2F)));
    c.drawPath(Path()..moveTo(x, top - s * .75)..lineTo(x, top - s * 1.35), _line(const Color(0xFF4A1A08), 2));
    c.drawPath(Path()..moveTo(x, top - s * 1.35)..lineTo(x + s * .5, top - s * 1.2 + math.sin(t * math.pi) * 1.5)..lineTo(x, top - s * 1.05)..close(), _fill(const Color(0xFFFFD54F)));
    for (final k in [-.62, .62]) {
      final o = Offset(x + s * k, y - s * .15), a = math.sin(t * math.pi / 15) * 3;
      c.drawCircle(o, s * .34, _fill(const Color(0xFF3B1205)));
      for (var i = 0; i < 6; i++) {
        c.drawLine(o, o + Offset(math.cos(a + i * math.pi / 3), math.sin(a + i * math.pi / 3)) * s * .3, _line(const Color(0xFFFFC107), 1.5));
      }
    }
  }

  void _trishul() {
    final x = w * .8, y = ground, s = h * .6, p = _line(const Color(0xFFFFE08A), 4);
    _disc(Offset(x, y - s * .72), h * .1, const Color(0x55FFF3C4));
    c.drawLine(Offset(x, y), Offset(x, y - s), p);
    c.drawPath(Path()..moveTo(x - s * .17, y - s * .96)..quadraticBezierTo(x - s * .2, y - s * .62, x, y - s * .62)..quadraticBezierTo(x + s * .2, y - s * .62, x + s * .17, y - s * .96), p);
    c.drawPath(Path()..moveTo(x - 6, y - s * .97)..lineTo(x, y - s * 1.1)..lineTo(x + 6, y - s * .97)..close(), _fill(const Color(0xFFFFE08A)));
    c.drawOval(Rect.fromCenter(center: Offset(x, y - s * .5), width: 22, height: 13), _fill(const Color(0xFFD32F2F)));
  }

  void _kash() {
    c.drawRect(Rect.fromLTRB(0, ground + 2, w, h), _fill(const Color(0xFF3F6B3A)));
    for (var i = 0; i < 34; i++) {
      final x = w * (i + _rnd(i)) / 34, s = h * (.14 + .15 * _rnd(i + 11)), lean = s * .25 + math.sin(t * math.pi / 3 + i * .5) * 4, e = Offset(x + lean, ground + 6 - s);
      c.drawLine(Offset(x, ground + 8), e, _line(const Color(0xFF6E8F4A), 1.3));
      c.drawLine(Offset.lerp(Offset(x, ground + 8), e, .5)!, e, _line(Colors.white.withValues(alpha: .88), 4.5));
    }
  }

  void _fireworks() {
    const cols = [Color(0xFFFFD54F), Color(0xFFFF6E9C), Color(0xFF6EE7FF), Color(0xFFB4FF9F), Color(0xFFFFA45B)];
    for (var i = 0; i < 5; i++) {
      final life = (t / 4 + i * .21) % 1, o = Offset(w * (.4 + .14 * i - .06 * (i % 2)), h * (.2 + .13 * (i % 3))), r = h * .2 * math.sqrt(life), a = (1 - life) * .95;
      for (var k = 0; k < 18; k++) {
        final d = Offset(math.cos(k * math.pi / 9), math.sin(k * math.pi / 9));
        c.drawLine(o + d * r * .55, o + d * r + Offset(0, life * life * 10), _line(cols[i].withValues(alpha: a), 1.8));
        c.drawCircle(o + d * r + Offset(0, life * life * 10), 1.7, _fill(Colors.white.withValues(alpha: a)));
      }
    }
  }

  void _flag() {
    final x = w * .6, y = h * .14, fw = w * .34, fh = fw * .6, p = Path();
    double wave(double u) => math.sin(u * math.pi * 2 - t * math.pi / 2) * h * .018 * (.3 + u);
    for (var i = 0; i <= 20; i++) {
      i == 0 ? p.moveTo(x, y) : p.lineTo(x + fw * i / 20, y + wave(i / 20));
    }
    for (var i = 20; i >= 0; i--) {
      p.lineTo(x + fw * i / 20, y + fh + wave(i / 20));
    }
    c.drawLine(Offset(x, y - 6), Offset(x, ground), _line(const Color(0xFFE8E0C9), 3));
    c.drawPath(p..close(), _fill(const Color(0xFF008C67)));
    c.drawCircle(Offset(x + fw * .45, y + fh / 2 + wave(.45)), fh / 3, _fill(const Color(0xFFF42A41)));
  }

  void _shaheed() {
    final y = ground, s = h * .5, x = w * .76;
    _disc(Offset(x, y - s * .55), h * .17, const Color(0xFFD32F2F));
    void pillar(double cx, double k, double lean) {
      final p = _line(const Color(0xFFF4F4F4), 4), a = s * k * .13, top = y - s * k;
      for (final q in [-1.0, 0.0, 1.0]) {
        c.drawLine(Offset(cx + q * a, y), Offset(cx + q * a, top + s * k * .25), p);
        c.drawLine(Offset(cx + q * a, top + s * k * .25), Offset(cx + q * a + lean, top), p);
      }
      c.drawLine(Offset(cx - a + lean, top), Offset(cx + a + lean, top), p);
    }

    pillar(x, 1, 0);
    for (final (d, k) in [(.1, .72), (.18, .54)]) {
      pillar(x - w * d, k, 0);
      pillar(x + w * d, k, 0);
    }
    c.drawRect(Rect.fromLTRB(0, y, w, h), _fill(const Color(0xFF15181C)));
    for (var i = 0; i < 9; i++) {
      final f = Offset(w * (.52 + .055 * i), y + h * .03);
      c.drawCircle(f, 3.6, _fill(i.isEven ? const Color(0xFFE53935) : const Color(0xFFFFB300)));
    }
  }

  void _snow() {
    for (var i = 0; i < 40; i++) {
      final y = ((_rnd(i) + t / 60 * (4 + (i % 4))) % 1) * h;
      c.drawCircle(Offset(_rnd(i + 50) * w + math.sin(t * math.pi / 5 + i) * 6, y), 1 + _rnd(i + 9) * 1.5, _fill(Colors.white.withValues(alpha: .75)));
    }
  }

  void _trees() {
    c.drawRect(Rect.fromLTRB(0, ground, w, h), _fill(const Color(0xFFE8F1F5)));
    for (final (tx, k) in [(.78, .6), (.62, .34), (.93, .4)]) {
      final x = w * tx, s = h * k;
      for (var i = 0; i < 3; i++) {
        final b = ground + 3 - s * .26 * i, hw = s * (.34 - .08 * i);
        c.drawPath(Path()..moveTo(x - hw, b)..lineTo(x, b - s * .48)..lineTo(x + hw, b)..close(), _fill(Color.lerp(const Color(0xFF12633F), const Color(0xFF1E8A58), i / 2)!));
        for (var q = -1; q <= 1; q++) {
          c.drawCircle(Offset(x + q * hw * .55, b - 4), 2.2, _fill([const Color(0xFFFFD54F), const Color(0xFFE53935), const Color(0xFF6EE7FF)][(q + i + 1) % 3].withValues(alpha: .6 + .4 * math.sin(t * math.pi + q + i))));
        }
      }
      _star(Offset(x, ground + 3 - s), s * .07, const Color(0xFFFFE082));
    }
  }

  void _powder() {
    const cols = [Color(0xFFFF4081), Color(0xFFFFEB3B), Color(0xFF00E5FF), Color(0xFF76FF03), Color(0xFFFF9100), Color(0xFFE040FB)];
    for (var i = 0; i < 9; i++) {
      final o = Offset(w * (.35 + .65 * _rnd(i + 5)), h * (.08 + .6 * _rnd(i + 31))), r = h * (.12 + .1 * _rnd(i + 77)) * (1 + .08 * math.sin(t * math.pi / 3 + i));
      c.drawCircle(o, r, Paint()..shader = RadialGradient(colors: [cols[i % 6].withValues(alpha: .75), cols[i % 6].withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r)));
      for (var k = 0; k < 12; k++) {
        final a = k * .52 + i;
        c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * r * (.5 + .6 * _rnd(i * 13 + k)), 1 + 2 * _rnd(k + i), _fill(cols[(i + k) % 6].withValues(alpha: .85)));
      }
    }
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.theme != theme;
}
