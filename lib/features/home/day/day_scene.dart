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
    case Scene.candles:
      return const [Color(0xFF08090C), Color(0xFF17191F), Color(0xFF2E2A2A)];
    case Scene.may:
      return const [Color(0xFF6E0B14), Color(0xFFB3141F), Color(0xFFE2553B)];
    case Scene.spring:
      return const [Color(0xFFB4480F), Color(0xFFE58A1F), Color(0xFFF9CF5A)];
    case Scene.harvest:
      return const [Color(0xFF7F8FA6), Color(0xFFD9B88A), Color(0xFFF6DDA0)];
    case Scene.kali:
      return const [Color(0xFF0A0508), Color(0xFF2E0812), Color(0xFF6B1120)];
    case Scene.shiva:
      return const [Color(0xFF070C22), Color(0xFF152A57), Color(0xFF3F6C9C)];
    case Scene.krishna:
      return const [Color(0xFF071B3B), Color(0xFF0E3F6B), Color(0xFF1F7C86)];
    case Scene.ganesh:
      return const [Color(0xFF8E2A08), Color(0xFFD65A0C), Color(0xFFF7A93B)];
    case Scene.kites:
      return const [Color(0xFF2479C7), Color(0xFF63B2EA), Color(0xFFCFEAF7)];
    case Scene.manasa:
      return const [Color(0xFF22403D), Color(0xFF3B6B5E), Color(0xFF7FA588)];
    case Scene.ganga:
      return const [Color(0xFF3A3570), Color(0xFFC0606A), Color(0xFFFFB45E)];
    case Scene.purnima:
      return const [Color(0xFF0B1338), Color(0xFF22306B), Color(0xFF6C72A8)];
    case Scene.vishnu:
      return const [Color(0xFF0E2A66), Color(0xFF2456A6), Color(0xFFE0A94A)];
    case Scene.ram:
    case Scene.hanuman:
      return const [Color(0xFF8A2A06), Color(0xFFD96A12), Color(0xFFFFC25C)];
    case Scene.mangal:
      return const [Color(0xFF7A1032), Color(0xFFB92E4A), Color(0xFFF0925A)];
    case Scene.sky:
      return _timeColors(skyAt(t.sun.alt, t.morning));
  }
}

/// সূর্যের উচ্চতা থেকে রঙের ঘর: সকাল ০ থেকে .৫, বিকাল .৫ থেকে ১, গোধূলি ও রাত ১ থেকে ২
double skyAt(double alt, bool morning) {
  const table = [(-14.0, -.14), (-6.0, -.05), (0.0, 0.0), (12.0, .12), (40.0, .5)];
  var v = alt <= -14 ? -.14 : .5;
  for (var i = 0; i < table.length - 1; i++) {
    final (a, x) = table[i];
    final (b, y) = table[i + 1];
    if (alt > a && alt <= b) v = x + (y - x) * (alt - a) / (b - a);
  }
  if (morning) return v < 0 ? 2 + v : v;
  return v < 0 ? 1 - v * 1.16 : 1 - v;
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
      case Scene.candles:
        _stars(14);
        _candles();
      case Scene.may:
        _gears();
        _redFlags();
      case Scene.spring:
        _disc(Offset(w * .84, h * .24), h * .09, const Color(0xFFFFF0A8));
        _blossoms();
        _petals(const [Color(0xFFD7263D), Color(0xFFFF7A1A), Color(0xFFFFC928)]);
      case Scene.harvest:
        _disc(Offset(w * .74, h * .44), h * .1, const Color(0xFFFFE9A8));
        _kites(2);
        _paddy();
      case Scene.kali:
        _stars(18);
        _khorgo();
        _hibiscus();
        _diyas(6);
      case Scene.shiva:
        _stars(44);
        _crescent(Offset(w * .6, h * .2), h * .075, star: false);
        _peaks();
        _lingam();
      case Scene.krishna:
        _stars(26);
        _moon(Offset(w * .9, h * .2), h * .07, 15);
        _feather(Offset(w * .78, h * .42), h * .34);
        _flute();
        _water(const Color(0xFF0A2B45));
      case Scene.ganesh:
        _garland();
        _alpona(Offset(w * .79, h * .48), h * .3, const Color(0x44FFF0C2));
        _ganesh();
      case Scene.kites:
        _clouds(.85);
        _kites(6);
        _village(const Color(0xFF1F5A3A));
      case Scene.manasa:
        _rain();
        _water(const Color(0xFF1B3B36));
        _snake();
      case Scene.ganga:
        _disc(Offset(w * .76, ground - h * .1), h * .12, const Color(0xFFFFD27A));
        _hills(const Color(0xFF6A3B57));
        _water(const Color(0xFF4A2F5E));
        _floats(7);
      case Scene.purnima:
        _stars(28);
        _moon(Offset(w * .78, h * .36), h * .18, 15);
        _hills(const Color(0xFF1B2450));
        _water(const Color(0xFF1A2350));
        _floats(5);
      case Scene.vishnu:
        _garland();
        _chakra(Offset(w * .67, h * .42), h * .13);
        _conch(Offset(w * .87, h * .52), h * .16);
        _diyas(5);
      case Scene.ram:
        _garland();
        _bow();
        _diyas(5);
      case Scene.hanuman:
        _garland();
        _gada();
        _diyas(5);
      case Scene.mangal:
        _garland();
        _alpona(Offset(w * .79, h * .47), h * .28, const Color(0x55FFE2A8));
        _ghot(Offset(w * .79, h * .6), h * .15);
        _diyas(6);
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
    final alt = theme.sun.alt, dark = alt < -7;
    if (alt < -3) _stars(dark ? 46 : 16);
    final moon = theme.moonUp;
    // দিনের আকাশে চাঁদ ফ্যাকাশে, তাই শুধু সন্ধ্যা থেকে ভোর পর্যন্ত আঁকা হয়
    if (moon != null && alt < 0) _moon(Offset(w * (.1 + .8 * moon), ground - math.sin(moon * math.pi) * h * .62), h * .09, theme.moonAge);
    if (alt > -3) {
      // দক্ষিণমুখী দাঁড়ালে সূর্য যেখানে: পূর্ব বাঁয়ে, পশ্চিম ডানে, উচ্চতা সত্যি কোণ অনুযায়ী
      final up = math.sin(alt * math.pi / 180);
      _disc(Offset(w * (.5 + .4 * theme.sun.side), ground - up * h * .68 + h * .02), h * .1, Color.lerp(const Color(0xFFFF7A3D), const Color(0xFFFFE27A), (up * 2.4).clamp(0, 1))!);
    }
    if (!dark) {
      _clouds(alt < 0 ? .25 : .8);
      _birds();
    }
    final green = Color.lerp(const Color(0xFF1F5A3A), const Color(0xFF071A1C), alt < -3 ? 1 : ((14 - alt) / 28).clamp(0.0, 1.0))!;
    _hills(Color.lerp(green, skyColors(theme)[2], .35)!);
    _river();
    _village(green, lights: alt < 0);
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

  void _crescent(Offset o, double r, {bool star = true}) {
    _disc(o, r * .9, const Color(0x33FFE9A8));
    c.drawPath(
      Path.combine(PathOperation.difference, Path()..addOval(Rect.fromCircle(center: o, radius: r)), Path()..addOval(Rect.fromCircle(center: o + Offset(r * .42, -r * .18), radius: r * .84))),
      _fill(const Color(0xFFFFE08A)),
    );
    if (star) _star(o + Offset(r * .55, -r * .1), r * .24, const Color(0xFFFFF3C4));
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

  // ---------- দিবস ----------
  void _flame(double x, double y, double s, int i) {
    final f = 1 + .12 * math.sin(t * math.pi * 3 + i * 1.7), lean = math.sin(t * math.pi * 1.5 + i) * s * .12;
    _disc(Offset(x, y - s * .9), s * .5, const Color(0x55FFB74D));
    c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x - s * .5, y - s * .7, x + lean, y - s * 1.8 * f)..quadraticBezierTo(x + s * .5, y - s * .7, x, y), _fill(const Color(0xFFFFC23D)));
    c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x - s * .22, y - s * .5, x + lean * .6, y - s * f)..quadraticBezierTo(x + s * .22, y - s * .5, x, y), _fill(const Color(0xFFFFF4C2)));
  }

  void _candles() {
    c.drawRect(Rect.fromLTRB(0, ground, w, h), _fill(const Color(0xFF0C0D10)));
    for (var i = 0; i < 11; i++) {
      final back = i.isOdd, x = w * (.5 + .048 * i), tall = h * (.16 + .2 * _rnd(i + 4)) * (back ? 1.15 : 1), y = ground + h * (back ? .0 : .06), k = h * .022;
      c.drawRRect(RRect.fromLTRBR(x - k, y - tall, x + k, y, Radius.circular(k * .5)), _fill(back ? const Color(0xFFB9AE9A) : const Color(0xFFF1E9D8)));
      _flame(x, y - tall, h * .04, i);
    }
    for (var i = 0; i < 7; i++) {
      c.drawCircle(Offset(w * (.53 + .07 * i), h * .965), h * .022, _fill(i.isEven ? const Color(0xFFC62828) : const Color(0xFFF2F2F2)));
    }
  }

  void _gears() {
    void gear(Offset o, double r, int n, double turn, Color x) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(turn);
      for (var i = 0; i < n; i++) {
        c.rotate(2 * math.pi / n);
        c.drawRRect(RRect.fromLTRBR(-r * .13, -r * 1.22, r * .13, -r * .8, Radius.circular(r * .04)), _fill(x));
      }
      c.drawCircle(Offset.zero, r * .8, _line(x, r * .36));
      for (var i = 0; i < 3; i++) {
        c.rotate(math.pi / 3);
        c.drawLine(Offset(-r * .7, 0), Offset(r * .7, 0), _line(x, r * .14));
      }
      c.restore();
    }

    final a = t * math.pi / 15;
    gear(Offset(w * .74, h * .5), h * .2, 12, a, const Color(0xFFFFD27A));
    gear(Offset(w * .74 + h * .37, h * .3), h * .115, 8, -a * 1.5 + .2, const Color(0xFFFFF0CF));
  }

  void _redFlags() {
    c.drawRect(Rect.fromLTRB(0, ground + 2, w, h), _fill(const Color(0xFF3B060B)));
    for (var i = 0; i < 9; i++) {
      final x = w * (.42 + .068 * i), y = ground + h * .06, s = h * (.19 + .05 * (i % 3)), v = math.sin(t * math.pi / 2 + i);
      c.drawCircle(Offset(x, y - h * .02), h * .034, _fill(const Color(0xFF3B060B)));
      c.drawLine(Offset(x, y), Offset(x, y - s), _line(const Color(0xFF3B060B), 2.4));
      if (i.isEven) c.drawPath(Path()..moveTo(x, y - s)..quadraticBezierTo(x + s * .3, y - s * 1.12 + v * 2, x + s * .55, y - s * .95 + v * 2)..lineTo(x + s * .55, y - s * .62 + v * 2)..quadraticBezierTo(x + s * .3, y - s * .78 + v * 2, x, y - s * .64)..close(), _fill(const Color(0xFFFF5A4A)));
    }
  }

  void _blossoms() {
    final p = _line(const Color(0xFF4A2410), h * .035);
    c.drawPath(Path()..moveTo(w * 1.02, h * .72)..quadraticBezierTo(w * .86, h * .5, w * .6, h * .52), p);
    c.drawPath(Path()..moveTo(w * .86, h * .55)..quadraticBezierTo(w * .8, h * .36, w * .67, h * .3), p..strokeWidth = h * .02);
    c.drawPath(Path()..moveTo(w * .95, h * .63)..quadraticBezierTo(w * .95, h * .44, w * .9, h * .36), p);
    for (final (i, (x, y, k)) in const [(.6, .52, 1.0), (.69, .5, .8), (.67, .3, 1.0), (.75, .36, .75), (.9, .36, .95), (.8, .52, .95), (.94, .5, .7)].indexed) {
      _flower(Offset(w * x, h * y + math.sin(t * math.pi / 5 + i) * 1.4), h * .075 * k, i.isEven ? const Color(0xFFD7263D) : const Color(0xFFFF6A1A));
    }
  }

  void _flower(Offset o, double r, Color x) {
    for (var i = 0; i < 5; i++) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(i * 2 * math.pi / 5);
      c.drawPath(Path()..moveTo(0, 0)..cubicTo(-r * .75, -r * .5, -r * .45, -r * 1.25, 0, -r * 1.15)..cubicTo(r * .45, -r * 1.25, r * .75, -r * .5, 0, 0), _fill(Color.lerp(x, Colors.white, i.isEven ? .1 : 0)!));
      c.restore();
    }
    c.drawCircle(o, r * .24, _fill(const Color(0xFFFFE082)));
  }

  void _petals(List<Color> cols) {
    for (var i = 0; i < 16; i++) {
      final y = ((_rnd(i) + t / 60 * (3 + (i % 3))) % 1) * h * 1.1 - h * .05, x = _rnd(i + 50) * w + math.sin(t * math.pi / 6 + i) * 12;
      c.save();
      c.translate(x, y);
      c.rotate(t * math.pi / 6 + i);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: h * .035, height: h * .02), _fill(cols[i % cols.length].withValues(alpha: .9)));
      c.restore();
    }
  }

  void _paddy() {
    final y = ground - h * .1;
    _hills(const Color(0xFFB49A6A));
    c.drawRect(Rect.fromLTRB(0, y, w, h), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFD9A93A), Color(0xFF8A5E14)]).createShader(Rect.fromLTRB(0, y, w, h)));
    for (var i = 0; i < 46; i++) {
      final x = w * (i + _rnd(i)) / 46, s = h * (.1 + .09 * _rnd(i + 12)), e = Offset(x + s * .35 + math.sin(t * math.pi / 3 + i * .4) * 2.5, h - h * .03 - s);
      c.drawPath(Path()..moveTo(x, h)..quadraticBezierTo(x, h - s, e.dx, e.dy), _line(const Color(0xFF9C6F18), 1.3));
      for (var k = 0; k < 4; k++) {
        c.drawCircle(e + Offset(k * 1.7, k * 2.3), 1.5, _fill(const Color(0xFFFFD45E)));
      }
    }
    // খেজুর গাছে রসের হাঁড়ি
    final x = w * .9;
    _palm(x, y + 4, h * .5, const Color(0xFF4B3311));
    c.drawOval(Rect.fromCenter(center: Offset(x + h * .075, y - h * .36), width: h * .085, height: h * .1), _fill(const Color(0xFFA5502A)));
    c.drawRect(Rect.fromCenter(center: Offset(x + h * .075, y - h * .41), width: h * .05, height: h * .02), _fill(const Color(0xFF7D3A1C)));
  }

  void _kites(int n) {
    const cols = [(Color(0xFFE53935), Color(0xFFFFEB3B)), (Color(0xFF7E57C2), Color(0xFFFFB74D)), (Color(0xFFFFB300), Color(0xFFD81B60)), (Color(0xFF00897B), Colors.white), (Color(0xFFD81B60), Color(0xFF80DEEA)), (Color(0xFF3949AB), Color(0xFFFFEE58))];
    for (var i = 0; i < n; i++) {
      final o = Offset(w * (.46 + .46 * ((i * .37) % 1)) + math.sin(t * math.pi / 10 + i * 2) * w * .03, h * (.14 + .5 * ((i * .29 + .1) % 1)) + math.cos(t * math.pi / 6 + i) * h * .03), s = h * (.085 + .03 * (i % 3));
      final (a, b) = cols[i % 6];
      c.drawPath(Path()..moveTo(o.dx, o.dy)..quadraticBezierTo(o.dx - w * .08, o.dy + h * .35, w * (.5 + .06 * i), ground), _line(Colors.white54, .8));
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(.3 + math.sin(t * math.pi / 3 + i) * .18);
      c.drawPath(Path()..moveTo(0, -s)..lineTo(s * .85, 0)..lineTo(0, s)..lineTo(-s * .85, 0)..close(), _fill(a));
      c.drawPath(Path()..moveTo(0, -s)..lineTo(s * .85, 0)..lineTo(0, 0)..close(), _fill(b));
      c.drawPath(Path()..moveTo(0, s)..lineTo(-s * .85, 0)..lineTo(0, 0)..close(), _fill(b));
      c.drawPath(Path()..moveTo(-s * .2, s * 1.3)..lineTo(0, s)..lineTo(s * .2, s * 1.3)..close(), _fill(a));
      c.restore();
    }
  }

  // ---------- পূজা ----------
  void _khorgo() {
    final o = Offset(w * .8, h * .44), s = h * .3;
    _disc(o, h * .13, const Color(0x66E53935));
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(.5);
    c.drawPath(
      Path()..moveTo(-s * .08, s * .55)..lineTo(-s * .1, -s * .2)..quadraticBezierTo(-s * .2, -s * .75, s * .3, -s * .95)..quadraticBezierTo(s * .52, -s * .6, s * .28, -s * .32)..quadraticBezierTo(s * .1, -s * .1, s * .1, s * .55)..close(),
      Paint()..shader = const LinearGradient(colors: [Color(0xFF9DA8B5), Color(0xFFF7FAFF), Color(0xFF8894A2)]).createShader(Rect.fromLTRB(-s * .2, -s, s * .5, s * .6)),
    );
    c.drawOval(Rect.fromCenter(center: Offset(s * .17, -s * .6), width: s * .2, height: s * .1), _fill(Colors.white));
    c.drawCircle(Offset(s * .17, -s * .6), s * .045, _fill(const Color(0xFFB71C1C)));
    c.drawRRect(RRect.fromLTRBR(-s * .2, s * .53, s * .22, s * .62, Radius.circular(s * .04)), _fill(const Color(0xFFFFC857)));
    c.drawRRect(RRect.fromLTRBR(-s * .07, s * .6, s * .09, s * .95, Radius.circular(s * .06)), _fill(const Color(0xFF7A1420)));
    c.restore();
  }

  void _hibiscus() {
    for (var i = 0; i <= 18; i++) {
      final u = i / 18, sway = math.sin(t * math.pi / 3 + u * 3) * 1.2;
      _flower(Offset(w * u, 4 + math.sin(u * math.pi * 3).abs() * h * .1 + sway), h * .032, const Color(0xFFD3121F));
    }
  }

  void _peaks() {
    void peak(double x, double top, double half, Color x1) {
      c.drawPath(Path()..moveTo(w * x - h * half, ground + 4)..lineTo(w * x, top)..lineTo(w * x + h * half, ground + 4)..close(), _fill(x1));
      final k = (ground - top) * .3, q = half * h * .3;
      c.drawPath(Path()..moveTo(w * x, top)..lineTo(w * x - q, top + k)..lineTo(w * x - q * .4, top + k * .78)..lineTo(w * x, top + k * 1.15)..lineTo(w * x + q * .45, top + k * .75)..lineTo(w * x + q, top + k)..close(), _fill(const Color(0xFFEAF4FF)));
    }

    peak(.95, h * .34, .62, const Color(0xFF274A78));
    peak(.5, h * .48, .5, const Color(0xFF203E68));
    peak(.76, h * .26, .72, const Color(0xFF315A8C));
    c.drawRect(Rect.fromLTRB(0, ground, w, h), _fill(const Color(0xFF0D1B38)));
  }

  void _lingam() {
    final x = w * .76, y = ground + h * .06, s = h * .15;
    _disc(Offset(x, y - s * 1.2), s * .8, const Color(0x6680D8FF));
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: s * 2.7, height: s * .6), _fill(const Color(0xFF11161F)));
    c.drawRRect(RRect.fromLTRBAndCorners(x - s * .5, y - s * 1.9, x + s * .5, y, topLeft: Radius.circular(s * .5), topRight: Radius.circular(s * .5)), _fill(const Color(0xFF1C2430)));
    for (final k in [1.45, 1.3, 1.15]) {
      c.drawLine(Offset(x - s * .32, y - s * k), Offset(x + s * .32, y - s * k), _line(const Color(0xFFF2F2F2), s * .06));
    }
    c.drawCircle(Offset(x, y - s * 1.3), s * .09, _fill(const Color(0xFFE53935)));
    for (final k in [-1.0, 0.0, 1.0]) {
      c.save();
      c.translate(x, y - s * 1.85);
      c.rotate(k * .9);
      c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(-s * .2, -s * .3, 0, -s * .6)..quadraticBezierTo(s * .2, -s * .3, 0, 0), _fill(const Color(0xFF4CAF50)));
      c.restore();
    }
    for (final k in [-1.9, 1.9]) {
      _flame(x + s * k, y - s * .1, s * .28, k.toInt());
    }
  }

  void _feather(Offset o, double s) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(.35 + math.sin(t * math.pi / 5) * .04);
    c.drawPath(Path()..moveTo(0, s * 1.15)..quadraticBezierTo(s * .08, s * .5, 0, -s * .2), _line(const Color(0xFFBFE6A0), 2.2));
    for (var i = 0; i < 26; i++) {
      for (final k in [-1.0, 1.0]) {
        final u = i / 26, y = s * (.95 - 1.1 * u), len = s * (.1 + .42 * math.sin(u * math.pi * .62));
        c.drawPath(Path()..moveTo(0, y)..quadraticBezierTo(k * len * .5, y - len * .25, k * len, y - len * .75), _line(Color.lerp(const Color(0xFF1B8A5A), const Color(0xFF7FD36B), u)!.withValues(alpha: .9), 1.5));
      }
    }
    for (final (r, x) in const [(.36, Color(0xFF2E9E63)), (.28, Color(0xFFD7A93B)), (.2, Color(0xFF19B5C9)), (.125, Color(0xFF15257A))]) {
      c.drawOval(Rect.fromCenter(center: Offset(0, -s * .22 + s * r * .2), width: s * r * 1.7, height: s * r * 2.1), _fill(x));
    }
    c.restore();
  }

  void _flute() {
    c.save();
    c.translate(w * .74, h * .72);
    c.rotate(-.28);
    final s = h * .44;
    c.drawRRect(RRect.fromLTRBR(-s, -s * .05, s, s * .05, Radius.circular(s * .05)), _fill(const Color(0xFFE5B04B)));
    for (final k in [-.97, -.72, .93]) {
      c.drawRect(Rect.fromLTWH(s * k, -s * .05, s * .05, s * .1), _fill(const Color(0xFF9A3B1B)));
    }
    for (var i = 0; i < 6; i++) {
      c.drawCircle(Offset(-s * .1 + i * s * .15, 0), s * .022, _fill(const Color(0xFF4A2410)));
    }
    for (final k in [.0, .5]) {
      c.drawPath(Path()..moveTo(s * .9, s * .05)..quadraticBezierTo(s * (.8 + k * .3), s * .25, s * (.92 + k * .2), s * .42 + math.sin(t * math.pi / 2) * 2), _line(const Color(0xFFFF6E6E), 2));
    }
    c.restore();
  }

  /// শান্ত জল, চাঁদ বা প্রদীপের আলো ঝিকমিক করে
  void _water(Color x) {
    c.drawRect(Rect.fromLTRB(0, ground, w, h), _fill(x));
    for (var i = 0; i < 16; i++) {
      final dx = _rnd(i + 200) * w + math.sin(t * math.pi / 5 + i) * 6, y = ground + 3 + _rnd(i + 230) * (h - ground - 5);
      c.drawLine(Offset(dx, y), Offset(dx + 14, y), _line(Colors.white.withValues(alpha: .18 + .12 * math.sin(t * math.pi / 2 + i)), 1));
    }
  }

  void _floats(int n) {
    for (var i = 0; i < n; i++) {
      final x = ((.08 + i / n + t / 60 * .4) % 1) * w, y = ground + h * (.05 + .055 * (i % 2)) + math.sin(t * math.pi / 2 + i) * 1, s = h * .038;
      for (final k in [-1.0, -.45, .45, 1.0]) {
        c.drawPath(Path()..moveTo(x, y)..quadraticBezierTo(x + k * s * 1.2, y - s * .1, x + k * s * 1.3, y - s * .75)..quadraticBezierTo(x + k * s * .5, y - s * .6, x, y), _fill(const Color(0xFFF59AB8)));
      }
      _flame(x, y - s * .25, s * .6, i);
    }
  }

  void _ganesh() {
    c.drawRect(Rect.fromLTRB(0, ground + 2, w, h), _fill(const Color(0xFF5A1805)));
    final o = Offset(w * .79, h * .47), s = h * .2;
    const skin = Color(0xFFFFE3B8), line = Color(0xFF8E2A08);
    _disc(o, s * 1.1, const Color(0x55FFE9A8));
    for (final k in [-1.0, 1.0]) {
      final ear = Path()..moveTo(o.dx + k * s * .5, o.dy - s * .55)..cubicTo(o.dx + k * s * 1.6, o.dy - s * .95, o.dx + k * s * 1.75, o.dy + s * .35, o.dx + k * s * .55, o.dy + s * .4)..close();
      c.drawPath(ear, _fill(skin));
      c.drawPath(ear, _line(line, 1.6));
    }
    c.drawPath(Path()..moveTo(o.dx - s * .62, o.dy - s * .7)..lineTo(o.dx - s * .42, o.dy - s * 1.15)..lineTo(o.dx, o.dy - s * 1.75)..lineTo(o.dx + s * .42, o.dy - s * 1.15)..lineTo(o.dx + s * .62, o.dy - s * .7)..close(), _fill(const Color(0xFFFFC107)));
    c.drawCircle(Offset(o.dx, o.dy - s * 1.1), s * .13, _fill(const Color(0xFFD81B60)));
    final face = Path()..addOval(Rect.fromCenter(center: o - Offset(0, s * .2), width: s * 1.5, height: s * 1.4));
    final trunk = Path()..moveTo(o.dx - s * .32, o.dy)..cubicTo(o.dx - s * .3, o.dy + s * .9, o.dx - s * .1, o.dy + s * 1.5, o.dx + s * .5, o.dy + s * 1.35)..cubicTo(o.dx + s * .8, o.dy + s * 1.2, o.dx + s * .55, o.dy + s * .85, o.dx + s * .38, o.dy + s * 1.02)..cubicTo(o.dx + s * .1, o.dy + s * 1.05, o.dx + s * .25, o.dy + s * .6, o.dx + s * .32, o.dy)..close();
    final head = Path.combine(PathOperation.union, face, trunk);
    c.drawPath(head, _fill(skin));
    c.drawPath(head, _line(line, 1.8));
    for (final k in [-1.0, 1.0]) {
      c.drawOval(Rect.fromCenter(center: o + Offset(k * s * .36, -s * .2), width: s * .24, height: s * .15), _fill(const Color(0xFF3B1205)));
      c.drawPath(Path()..moveTo(o.dx + k * s * .4, o.dy + s * .36)..quadraticBezierTo(o.dx + k * s * .62, o.dy + s * .62, o.dx + k * s * .8, o.dy + s * .52), _line(Colors.white, s * .11));
    }
    for (final k in [.52, .62, .72]) {
      c.drawLine(o - Offset(s * .24, s * k), o + Offset(s * .24, -s * k), _line(const Color(0xFFD84315), 2));
    }
    // লাড্ডুর থালা
    for (var i = 0; i < 5; i++) {
      c.drawCircle(Offset(o.dx - s * 2.3 + i * s * .34, ground + h * .035), s * .2, _fill(const Color(0xFFFFB300)));
    }
  }

  void _rain() {
    for (var i = 0; i < 44; i++) {
      final y = ((_rnd(i) + t * (.5 + .1 * (i % 3))) % 1) * ground, x = _rnd(i + 70) * w * 1.05;
      c.drawLine(Offset(x, y), Offset(x - 3, y + h * .05), _line(Colors.white.withValues(alpha: .32), 1.1));
    }
  }

  void _snake() {
    final x = w * .8, y = ground + h * .03, s = h * .3, sway = math.sin(t * math.pi / 4) * s * .05;
    final p = _line(const Color(0xFF12241D), s * .16);
    c.drawPath(Path()..moveTo(x - s * .7, y)..quadraticBezierTo(x - s * .2, y - s * .25, x + s * .4, y - s * .02)..quadraticBezierTo(x + s * .65, y - s * .3, x + s * .1, y - s * .42)..quadraticBezierTo(x - s * .1, y - s * .6, x + sway, y - s * 1.0), p);
    final o = Offset(x + sway, y - s * 1.12);
    c.drawPath(Path()..moveTo(o.dx, o.dy + s * .38)..cubicTo(o.dx - s * .5, o.dy + s * .1, o.dx - s * .36, o.dy - s * .36, o.dx, o.dy - s * .36)..cubicTo(o.dx + s * .36, o.dy - s * .36, o.dx + s * .5, o.dy + s * .1, o.dx, o.dy + s * .38), _fill(const Color(0xFF1E3A2F)));
    for (final k in [.02, .1, .18, .26]) {
      c.drawLine(o + Offset(-s * (.15 - k * .35), s * k), o + Offset(s * (.15 - k * .35), s * k), _line(const Color(0xFFB9C98A), 1.6));
    }
    c.drawPath(Path()..moveTo(o.dx, o.dy - s * .34)..lineTo(o.dx, o.dy - s * .46)..lineTo(o.dx - s * .05, o.dy - s * .53)..moveTo(o.dx, o.dy - s * .46)..lineTo(o.dx + s * .05, o.dy - s * .53), _line(const Color(0xFFE53935), 1.6));
    for (final k in [-1.0, 1.0]) {
      c.drawCircle(o + Offset(k * s * .11, -s * .16), s * .035, _fill(const Color(0xFFFFEB3B)));
    }
    _lotus(Offset(w * .6, ground + h * .02), h * .075, const Color(0xFFF8BBD0));
    _lotus(Offset(w * .95, ground + h * .05), h * .06, const Color(0xFFF8BBD0));
  }

  void _chakra(Offset o, double r) {
    _disc(o, r * .9, const Color(0x55FFE08A));
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * math.pi / 10);
    final p = _line(const Color(0xFFFFD45E), r * .16);
    c.drawCircle(Offset.zero, r * .78, p);
    for (var i = 0; i < 16; i++) {
      c.rotate(math.pi / 8);
      if (i.isEven) c.drawLine(Offset.zero, Offset(0, -r * .74), _line(const Color(0xFFFFE9A8), r * .07));
      c.drawPath(Path()..moveTo(-r * .12, -r * .84)..lineTo(r * .06, -r * 1.12)..lineTo(r * .12, -r * .84)..close(), _fill(const Color(0xFFFFD45E)));
    }
    c.drawCircle(Offset.zero, r * .18, _fill(const Color(0xFFB5651D)));
    c.restore();
  }

  void _conch(Offset o, double s) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(.5 + math.sin(t * math.pi / 5) * .04);
    final p = Path()..moveTo(0, -s * 1.05)..cubicTo(s * .9, -s * .75, s * .75, s * .35, s * .1, s * 1.1)..cubicTo(-s * .2, s * .6, -s * .85, s * .2, -s * .62, -s * .35)..cubicTo(-s * .5, -s * .75, -s * .25, -s * .85, 0, -s * 1.05);
    c.drawPath(p, Paint()..shader = const LinearGradient(colors: [Color(0xFFE9D9C3), Colors.white, Color(0xFFF3C9B8)]).createShader(Rect.fromCircle(center: Offset.zero, radius: s)));
    c.drawPath(Path()..moveTo(-s * .05, -s * .4)..cubicTo(s * .5, -s * .1, s * .35, s * .5, s * .1, s * .95)..cubicTo(s * .05, s * .4, -s * .2, 0, -s * .05, -s * .4), _fill(const Color(0xFFE79A8A)));
    for (final k in [.95, .78, .62]) {
      c.drawArc(Rect.fromCenter(center: Offset(-s * .02, -s * k), width: s * (1.55 - k), height: s * .22), 0, math.pi, false, _line(const Color(0xFFC79F7A), 1.3));
    }
    c.restore();
  }

  void _bow() {
    final o = Offset(w * .76, h * .47), s = h * .33;
    _disc(o, h * .12, const Color(0x55FFF0B8));
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-.35);
    c.drawPath(Path()..moveTo(-s * .1, -s)..cubicTo(s * .15, -s * .85, s * .2, -s * .55, s * .42, -s * .18)..quadraticBezierTo(s * .5, 0, s * .42, s * .18)..cubicTo(s * .2, s * .55, s * .15, s * .85, -s * .1, s), _line(const Color(0xFFFFE08A), s * .09));
    c.drawPath(Path()..moveTo(-s * .1, -s)..lineTo(-s * .32, 0)..lineTo(-s * .1, s), _line(Colors.white, 1.4));
    c.drawLine(Offset(-s * .32, 0), Offset(s * .95, 0), _line(const Color(0xFF6B2408), s * .045));
    c.drawPath(Path()..moveTo(s * .9, -s * .1)..lineTo(s * 1.18, 0)..lineTo(s * .9, s * .1)..close(), _fill(const Color(0xFFFFE08A)));
    for (final k in [0.0, .09, .18]) {
      c.drawLine(Offset(-s * .3 + s * k, 0), Offset(-s * .42 + s * k, -s * .11), _line(const Color(0xFFD32F2F), 2));
      c.drawLine(Offset(-s * .3 + s * k, 0), Offset(-s * .42 + s * k, s * .11), _line(const Color(0xFFD32F2F), 2));
    }
    c.restore();
  }

  void _gada() {
    final o = Offset(w * .78, h * .46), s = h * .3;
    _disc(o, h * .13, const Color(0x55FFF0B8));
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(.6);
    final gold = Paint()..shader = const LinearGradient(colors: [Color(0xFFB97A1E), Color(0xFFFFE28A), Color(0xFFC98A22)]).createShader(Rect.fromCircle(center: Offset(0, -s * .55), radius: s * .45));
    c.drawRRect(RRect.fromLTRBR(-s * .06, -s * .2, s * .06, s * 1.05, Radius.circular(s * .05)), gold);
    c.drawCircle(Offset(0, -s * .55), s * .42, gold);
    for (final k in [-.24, 0.0, .24]) {
      c.drawOval(Rect.fromCenter(center: Offset(0, -s * .55), width: s * k.abs() * 2.2 + 1, height: s * .84), _line(const Color(0xFF8A5212), 1.4));
    }
    c.drawCircle(Offset(0, -s * 1.02), s * .09, gold);
    for (final y in [-.13, .0, .92]) {
      c.drawRRect(RRect.fromLTRBR(-s * .13, s * y, s * .13, s * (y + .07), Radius.circular(s * .03)), _fill(const Color(0xFFD32F2F)));
    }
    c.restore();
  }

  /// মঙ্গলঘট: আমপাতা ও ডাব
  void _ghot(Offset o, double s) {
    final pot = Path()..moveTo(o.dx - s * .42, o.dy - s * .55)..cubicTo(o.dx - s * 1.15, o.dy - s * .2, o.dx - s * .95, o.dy + s * .9, o.dx, o.dy + s * .95)..cubicTo(o.dx + s * .95, o.dy + s * .9, o.dx + s * 1.15, o.dy - s * .2, o.dx + s * .42, o.dy - s * .55)..close();
    for (final k in [-1.0, -.5, 0.0, .5, 1.0]) {
      c.save();
      c.translate(o.dx, o.dy - s * .6);
      c.rotate(k * 1.15);
      c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(-s * .24, -s * .55, 0, -s * 1.05)..quadraticBezierTo(s * .24, -s * .55, 0, 0), _fill(const Color(0xFF2E7D32)));
      c.restore();
    }
    c.drawOval(Rect.fromCenter(center: Offset(o.dx, o.dy - s * .95), width: s * .85, height: s * .8), _fill(const Color(0xFF8BC34A)));
    c.drawPath(pot, _fill(const Color(0xFFD0742C)));
    c.drawRRect(RRect.fromLTRBR(o.dx - s * .55, o.dy - s * .68, o.dx + s * .55, o.dy - s * .5, Radius.circular(s * .08)), _fill(const Color(0xFFE99A4B)));
    c.drawCircle(o + Offset(0, s * .16), s * .2, _fill(const Color(0xFFD32F2F)));
    for (final k in [-1.0, 1.0]) {
      c.drawArc(Rect.fromCenter(center: o + Offset(k * s * .5, s * .2), width: s * .3, height: s * .5), 0, math.pi * 2, false, _line(const Color(0xFFFFF3D0), 1.5));
    }
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.theme != theme;
}
