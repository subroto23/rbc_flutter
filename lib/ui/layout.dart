import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:rbc_flutter_professional/features/fund/fund_data.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

/*
 * ওয়েবের Tailwind ক্লাসগুলোর ছোট ছোট প্রতিরূপ, যাতে ওয়েবের পাতা হুবহু মাপে নেটিভ স্ক্রিনে আনা যায়।
 * মাপগুলো CSS px-এ (Flutter-এর dp-র সমান)।
 */

const _lineHeights = <int, double>{12: 16, 14: 20, 16: 24, 18: 28, 20: 28, 24: 32, 30: 36};

/// [s] আকার; [lh] লাইনের উচ্চতা px-এ (না দিলে Tailwind-এর, তা-ও না থাকলে body-র ১.৭ গুণ)।
TextStyle ts(double s, {double? lh, int w = 400, Color? c, TextDecoration? deco, double? track, bool mono = false}) => TextStyle(
      fontFamily: mono ? 'monospace' : 'Inter',
      fontFamilyFallback: const ['Kalpurush'],
      fontSize: s,
      height: (lh ?? (s == s.roundToDouble() ? _lineHeights[s.toInt()] : null) ?? s * 1.7) / s,
      leadingDistribution: TextLeadingDistribution.even,
      fontWeight: FontWeight.values[(w ~/ 100) - 1],
      fontFeatures: const [ui.FontFeature.tabularFigures()],
      letterSpacing: track ?? 0,
      color: c ?? C.ink,
      decoration: deco ?? TextDecoration.none,
      decorationColor: c,
    );

/// লাইনের উচ্চতা ওয়েবের মতো ঠিক ততটাই থাকে; বাংলা ও ইংরেজি ফন্ট মিশলেও বাড়ে না।
StrutStyle _strut(double s, double? lh) => StrutStyle.fromTextStyle(ts(s, lh: lh), forceStrutHeight: true);

class T extends StatelessWidget {
  const T(this.text, {super.key, this.s = 17, this.lh, this.w = 400, this.c, this.max, this.align, this.deco, this.track, this.mono = false});

  final String text;
  final double s;
  final double? lh;
  final int w;
  final Color? c;

  /// 1 হলে truncate
  final int? max;
  final TextAlign? align;
  final TextDecoration? deco;
  final double? track;
  final bool mono;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: ts(s, lh: lh, w: w, c: c, deco: deco, track: track, mono: mono),
        strutStyle: _strut(s, lh),
        maxLines: max,
        softWrap: max != 1,
        overflow: max == null ? null : TextOverflow.ellipsis,
        textAlign: align,
      );
}

/// একই লাইনে নানা রকম লেখা। অংশে যা বলা নেই, তা মূল মাপ থেকে আসে।
class TR extends StatelessWidget {
  const TR(this.parts, {super.key, this.s = 17, this.lh, this.w = 400, this.c, this.max, this.align});

  final List<InlineSpan> parts;
  final double s;
  final double? lh;
  final int w;
  final Color? c;
  final int? max;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(style: ts(s, lh: lh, w: w, c: c), children: parts),
        strutStyle: parts.any((p) => p is! TextSpan || (p.style?.fontSize ?? s) > s) ? null : _strut(s, lh),
        maxLines: max,
        overflow: max == null ? null : TextOverflow.ellipsis,
        textAlign: align,
      );
}

TextSpan sp(String text, {double? s, int? w, Color? c, TextDecoration? deco, bool mono = false}) => TextSpan(
      text: text,
      style: TextStyle(
        fontSize: s,
        fontWeight: w == null ? null : FontWeight.values[(w ~/ 100) - 1],
        color: c,
        decoration: deco,
        decorationColor: c,
        fontFamily: mono ? 'monospace' : null,
      ),
    );
TextSpan b(String text, {Color? c, double? s}) => sp(text, w: 700, c: c, s: s);
WidgetSpan inline(Widget child) => WidgetSpan(child: child, alignment: PlaceholderAlignment.middle);

Widget hs(List<Widget> children, {Key? key, double gap = 0, CrossAxisAlignment x = CrossAxisAlignment.center, MainAxisAlignment m = MainAxisAlignment.start, bool min = false}) =>
    Row(
      key: key,
      spacing: gap,
      crossAxisAlignment: x,
      mainAxisAlignment: m,
      mainAxisSize: min ? MainAxisSize.min : MainAxisSize.max,
      textBaseline: x == CrossAxisAlignment.baseline ? TextBaseline.alphabetic : null,
      children: children,
    );

Widget vs(List<Widget> children, {double gap = 0, CrossAxisAlignment x = CrossAxisAlignment.stretch}) =>
    Column(spacing: gap, mainAxisSize: MainAxisSize.min, crossAxisAlignment: x, children: children);

const left = CrossAxisAlignment.start;
const top = CrossAxisAlignment.start;
const base = CrossAxisAlignment.baseline;

Widget ex(Widget child, [int flex = 1]) => Expanded(flex: flex, child: child);
Widget fx(Widget child) => Flexible(child: child);
Widget wr(List<Widget> children, {double gap = 0, double? run, WrapAlignment m = WrapAlignment.start, WrapCrossAlignment x = WrapCrossAlignment.center}) =>
    Wrap(spacing: gap, runSpacing: run ?? gap, alignment: m, crossAxisAlignment: x, children: children);
Widget gapH(double h) => SizedBox(height: h);

EdgeInsets pa(double v) => EdgeInsets.all(v);
EdgeInsets pd(double x, [double y = 0]) => EdgeInsets.symmetric(horizontal: x, vertical: y);
EdgeInsets po({double l = 0, double t = 0, double r = 0, double b = 0}) => EdgeInsets.fromLTRB(l, t, r, b);

/// রং, বর্ডার, গোল কোণা ও ভেতরের ফাঁক এক জায়গায়।
Widget box(Widget? child, {Key? key, Color? bg, Color? bd, double bw = 1, double r = 0, BorderRadius? br, EdgeInsets? p, EdgeInsets? mg, double? w, double? h, bool clip = false, List<BoxShadow>? shadow, Alignment? al, Gradient? grad, Border? border}) =>
    Container(
      key: key,
      width: w,
      height: h,
      margin: mg,
      padding: p,
      alignment: al,
      clipBehavior: clip ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: bg,
        gradient: grad,
        border: border ?? (bd == null ? null : Border.all(color: bd, width: bw)),
        borderRadius: border != null && !border.isUniform ? null : br ?? (r > 0 ? BorderRadius.circular(r) : null),
        boxShadow: shadow,
      ),
      child: child,
    );

Border topLine([Color? c]) => Border(top: BorderSide(color: c ?? C.line));
Border bottomLine([Color? c]) => Border(bottom: BorderSide(color: c ?? C.line));

const shadowSm = [BoxShadow(color: Color(0x0D000000), offset: Offset(0, 1), blurRadius: 2)];
const shadowLg = [
  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 10), blurRadius: 15, spreadRadius: -3),
  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4), blurRadius: 6, spreadRadius: -4),
];

/// divide-y: সারিগুলোর মাঝে দাগ
Widget divided(List<Widget> rows, {Color? c}) => vs([
      for (var i = 0; i < rows.length; i++) i == 0 ? rows[i] : DecoratedBox(decoration: BoxDecoration(border: topLine(c)), position: DecorationPosition.foreground, child: Padding(padding: po(t: 1), child: rows[i])),
    ]);

/// divide-x সহ সমান ভাগের ঘর
Widget dividedX(List<Widget> cells) => IntrinsicHeight(
      child: hs([
        for (var i = 0; i < cells.length; i++) ex(i == 0 ? cells[i] : DecoratedBox(decoration: BoxDecoration(border: Border(left: BorderSide(color: C.line))), child: cells[i])),
      ], x: CrossAxisAlignment.stretch),
    );

/// সমান মাপের কলামে সাজানো (grid-cols-n)
Widget grid(List<Widget> cells, {int cols = 2, double gap = 8, double? run}) => vs([
      for (var i = 0; i < cells.length; i += cols)
        IntrinsicHeight(child: hs([for (var k = i; k < i + cols; k++) ex(k < cells.length ? cells[k] : const SizedBox())], gap: gap, x: CrossAxisAlignment.stretch)),
    ], gap: run ?? gap);

/// ওয়েবের Icon.jsx (২৪px ঘর, রেখার আইকন)
class Ic extends StatelessWidget {
  const Ic(this.name, {super.key, this.size = 18, this.c, this.stroke = 2});

  final String name;
  final double size;
  final Color? c;
  final double stroke;

  static final _paths = <String, Path>{};

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(_paths[name] ??= parseSvgPathData(fundIcons[name] ?? fundIcons['list']!), c ?? IconTheme.of(context).color ?? C.ink, stroke, 24),
      );
}

const _whatsapp =
    'M380.9 97.1C339 55.1 283.2 32 223.9 32c-122.4 0-222 99.6-222 222 0 39.1 10.2 77.3 29.6 111L0 480l117.7-30.9c32.4 17.7 68.9 27 106.1 27h.1c122.3 0 224.1-99.6 224.1-222 0-59.3-25.2-115-67.1-157zm-157 341.6c-33.2 0-65.7-8.9-94-25.7l-6.7-4-69.8 18.3L72 359.2l-4.4-7c-18.5-29.4-28.2-63.3-28.2-98.2 0-101.7 82.8-184.5 184.6-184.5 49.3 0 95.6 19.2 130.4 54.1 34.8 34.9 56.2 81.2 56.1 130.5 0 101.8-84.9 184.6-186.6 184.6zm101.2-138.2c-5.5-2.8-32.8-16.2-37.9-18-5.1-1.9-8.8-2.8-12.5 2.8-3.7 5.6-14.3 18-17.6 21.8-3.2 3.7-6.5 4.2-12 1.4-32.6-16.3-54-29.1-75.5-66-5.7-9.8 5.7-9.1 16.3-30.3 1.8-3.7.9-6.9-.5-9.7-1.4-2.8-12.5-30.1-17.1-41.2-4.5-10.8-9.1-9.3-12.5-9.5-3.2-.2-6.9-.2-10.6-.2-3.7 0-9.7 1.4-14.8 6.9-5.1 5.6-19.4 19-19.4 46.3 0 27.3 19.9 53.7 22.6 57.4 2.8 3.7 39.1 59.7 94.8 83.8 35.2 15.2 49 16.5 66.6 13.9 10.7-1.6 32.8-13.4 37.4-26.4 4.6-13 4.6-24.1 3.2-26.4-1.3-2.5-5-3.9-10.5-6.6z';

class WhatsAppMark extends StatelessWidget {
  const WhatsAppMark({super.key, required this.size, required this.c});

  final double size;
  final Color c;
  static final _path = parseSvgPathData(_whatsapp);

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _IconPainter(_path, c, 0, 512, dx: 32));
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.path, this.color, this.stroke, this.viewBox, {this.dx = 0});

  final Path path;
  final Color color;
  final double stroke, viewBox, dx;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / viewBox)
      ..translate(dx, 0);
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    if (stroke > 0) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.path != path || old.color != color || old.stroke != stroke;
}

/// আইকনের রঙিন ঘর
Widget iconBox(String icon, {double size = 36, double icon_ = 18, double r = 12, Color? bg, Color? c, Color? bd}) =>
    box(Center(child: Ic(icon, size: icon_, c: c)), w: size, h: size, r: r, bg: bg, bd: bd);

/// নামের প্রথম অক্ষরের গোল ঘর
Widget avatar(String name, {double size = 36, double s = 14, Color? bg, Color? c, int w = 700}) =>
    box(Center(child: T(firstLetterOf(name), s: s, lh: s * 1.4, w: w, c: c ?? C.brand)), w: size, h: size, r: size, bg: bg ?? C.brandA(.12));

String firstLetterOf(String name) => name.trim().isEmpty ? '?' : String.fromCharCode(name.trim().runes.first).toUpperCase();

/// ড্যাশ দাগের বর্ডার
class Dashed extends StatelessWidget {
  const Dashed({super.key, required this.child, this.r = 8, this.c, this.w = 1, this.p});

  final Widget child;
  final double r, w;
  final Color? c;
  final EdgeInsets? p;

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _DashPainter(c ?? C.line, r, w),
        child: Padding(padding: p ?? EdgeInsets.zero, child: child),
      );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius, this.width);

  final Color color;
  final double radius, width;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(width / 2), Radius.circular(radius)));
    canvas.drawPath(
      dashPath(line, dashArray: CircularIntervalList([width * 3, width * 3])),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// animate-pulse ঘর
class Skel extends StatefulWidget {
  const Skel({super.key, this.h, this.w, this.r = 12, this.a = .5});

  final double? h, w;
  final double r, a;

  @override
  State<Skel> createState() => _SkelState();
}

class _SkelState extends State<Skel> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 1), lowerBound: .5, value: 1)..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _pulse, child: box(null, h: widget.h, w: widget.w, r: widget.r, bg: C.lineA(widget.a)));
}

/// অগ্রগতির বার
class Bar extends StatelessWidget {
  const Bar(this.value, this.max, {super.key, this.over = false, this.c, this.h = 8, this.track, this.min = 0});

  final num value, max;
  final bool over;
  final Color? c, track;
  final double h, min;

  @override
  Widget build(BuildContext context) {
    final part = max > 0 ? (value / max).clamp(0, 1).toDouble() : (value > 0 ? 1.0 : 0.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(h),
      child: Container(
        height: h,
        color: track ?? C.lineA(.7),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: part < min ? min : part),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOut,
          builder: (_, v, __) => FractionallySizedBox(
            widthFactor: v,
            child: DecoratedBox(decoration: BoxDecoration(color: over ? tw('rose', 500) : c ?? C.solid, borderRadius: BorderRadius.circular(h)), child: const SizedBox.expand()),
          ),
        ),
      ),
    );
  }
}

/// সাদা ঘর, চাইলে শিরোনাম ও ডানে কাজ
class CardBox extends StatelessWidget {
  const CardBox({super.key, this.title, this.action, required this.child});

  final String? title;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => box(
        vs([
          if (title != null || action != null)
            Padding(padding: po(b: 12), child: hs([ex(title == null ? const SizedBox() : T(title!, s: 15, w: 700)), if (action != null) action!], gap: 8)),
          child,
        ]),
        bg: C.surface,
        bd: C.line,
        r: 12,
        p: pa(16),
      );
}

class Empty extends StatelessWidget {
  const Empty(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Dashed(p: pd(16, 32), child: SizedBox(width: double.infinity, child: T(text, s: 14, c: C.muted, align: TextAlign.center)));
}

/// ছোট রঙিন লেখা
Widget badge(String text, {Color? bg, Color? c, double s = 11, double? lh, int w = 600, double r = 6, EdgeInsets? p}) =>
    box(T(text, s: s, lh: lh ?? s * 1.7, w: w, c: c), bg: bg, r: r, p: p ?? pd(8, 2));
Widget pill(String text, {Color? bg, Color? c, double s = 12, int w = 600, EdgeInsets? p}) => badge(text, bg: bg, c: c, s: s, lh: s == 12 ? 16 : null, w: w, r: 99, p: p);

/// রঙিন নোটের ঘর
Widget note(String text, {Color? bg, Color? c, double s = 13, double? lh, double r = 8, EdgeInsets? p}) =>
    box(T(text, s: s, lh: lh ?? s * 1.625, c: c), bg: bg ?? C.lineA(.35), r: r, p: p ?? pd(12, 8));

/// মাপের চেয়ে ছোট পর্দায় আড়াআড়ি সরানো সারি
Widget hScroll(List<Widget> children, {double gap = 6, EdgeInsets? p, ScrollController? controller}) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      controller: controller,
      padding: p,
      child: hs(children, gap: gap, min: true),
    );
