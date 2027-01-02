import 'package:flutter/widgets.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart' show P;
import 'package:path_drawing/path_drawing.dart';

/// ওয়েবের পঞ্জিকার আইকনগুলো, একই রেখায়।
class Ink {
  const Ink(this.d, {this.tint = 0, this.fill = 0, this.line = 0, this.w = -1});

  final String d;

  /// আইকনের নিজের রঙে ভরাট, কতটা গাঢ়
  final double tint;

  /// নির্দিষ্ট রং (শুধু লোগোতে)
  final int fill, line;
  final double w;
}

class PIcon extends StatelessWidget {
  const PIcon(this.name, {super.key, this.size = 21, this.c, this.stroke = 1.8});

  final String name;
  final double size, stroke;
  final Color? c;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _Painter(name, c ?? P.brand, stroke));
}

final _paths = <String, Path>{};

class _Painter extends CustomPainter {
  _Painter(this.name, this.c, this.stroke);

  final String name;
  final Color c;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / (name == 'logo' ? 64 : 24));
    for (final i in _icons[name]!) {
      final path = _paths[i.d] ??= parseSvgPathData(i.d);
      if (i.fill != 0) canvas.drawPath(path, Paint()..color = Color(i.fill));
      if (i.tint > 0) canvas.drawPath(path, Paint()..color = c.withValues(alpha: i.tint));
      if (i.w == 0) continue;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i.w > 0 ? i.w : stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = i.line != 0 ? Color(i.line) : i.tint > 0 && i.tint < 1 ? c.withValues(alpha: i.tint) : c,
      );
    }
  }

  @override
  bool shouldRepaint(_Painter old) => old.name != name || old.c != c || old.stroke != stroke;
}

const _icons = <String, List<Ink>>{
  'tick': [Ink('M5 12.5l4.5 4.5L19 7')],
  'clock': [Ink('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z'), Ink('M12 7v5l3.5 2')],
  'prev': [Ink('M15 5l-7 7 7 7')],
  'next': [Ink('M9 5l7 7-7 7')],
  'swap': [Ink('M4 8h15l-4-4M20 16H5l4 4')],
  'cal': [Ink('M5 5h14a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-12a2 2 0 0 1 2 -2z'), Ink('M3 10h18M8 3v4M16 3v4')],
  'panch': [Ink('M5 3h11l3 3v15H5z'), Ink('M8 9h8M8 13h8M8 17h5')],
  'puja': [Ink('M12 3c2 3 4 4.5 4 8a4 4 0 0 1-8 0c0-3.5 2-5 4-8z'), Ink('M6 21h12')],
  'ekadashi': [Ink('M20 14.5A8 8 0 0 1 9.5 4a8 8 0 1 0 10.5 10.5z')],
  'moon': [Ink('M4 12a8 8 0 1 0 16 0a8 8 0 1 0 -16 0z'), Ink('M12 4a8 8 0 0 1 0 16z', tint: 1)],
  'vrat': [Ink('M12 3v3M12 18v3M5 12H3M21 12h-2'), Ink('M7 12a5 5 0 1 0 10 0a5 5 0 1 0 -10 0z')],
  'grahan': [Ink('M3 12a7 7 0 1 0 14 0a7 7 0 1 0 -14 0z'), Ink('M9 12a6 6 0 1 0 12 0a6 6 0 1 0 -12 0z', tint: 0.25)],
  'divas': [Ink('M5 21V4M5 4h11l-2 4 2 4H5')],
  'months': [Ink('M5 4h14a2 2 0 0 1 2 2v13a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-13a2 2 0 0 1 2 -2z'), Ink('M3 9h18M7 13h4M7 17h4M14 13h3')],
  'marriage': [Ink('M3.5 14a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0 -11 0z'), Ink('M9.5 14a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0 -11 0z'), Ink('M7.5 5.5l1.5-2h6l1.5 2-4.5 3z')],
  'shubh': [Ink('M12 3l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.4 6.8 19.2l1-5.9L3.5 9.2l5.9-.8z')],
  'rashi': [Ink('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z'), Ink('M12 3v18M3 12h18M5.6 5.6l12.8 12.8M18.4 5.6L5.6 18.4')],
  'jotok': [Ink('M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z')],
  'tools': [Ink('M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z'), Ink('M12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M5 19l2-2M17 7l2-2')],
  'day': [Ink('M5 5h11a2 2 0 0 1 2 2v11a2 2 0 0 1 -2 2h-11a2 2 0 0 1 -2 -2v-11a2 2 0 0 1 2 -2z'), Ink('M3 10h15M7 3v4M14 3v4'), Ink('M13.8 17a3.2 3.2 0 1 0 6.4 0a3.2 3.2 0 1 0 -6.4 0z'), Ink('M19.4 19.4L22 22')],
  'age': [Ink('M4 21h16'), Ink('M5 21v-7a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v7'), Ink('M5 16c1.2 1 2.5 1 3.5 0s2.3-1 3.5 0 2.3 1 3.5 0 2.3-1 3.5 0'), Ink('M12 12V9'), Ink('M12 4c1 1.2 1 2.3 0 3-1-.7-1-1.8 0-3z')],
  'download': [Ink('M12 3v12M7 10l5 5 5-5'), Ink('M4 17v3h16v-3')],
  'settings': [Ink('M9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z'), Ink('M12 2.5v3M12 18.5v3M4.2 6.2l2.1 2.1M17.7 15.7l2.1 2.1M2.5 12h3M18.5 12h3M4.2 17.8l2.1-2.1M17.7 8.3l2.1-2.1')],
  'bell': [Ink('M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z'), Ink('M10 20a2 2 0 0 0 4 0')],
  'club': [Ink('M3 11l9-7 9 7'), Ink('M5 10v10h14V10'), Ink('M10 20v-6h4v6')],
  'shraddha': [Ink('M4 15h16c0 2.8-3.6 5-8 5s-8-2.2-8-5z'), Ink('M12 12c-1.6-1.3-1.8-3.2 0-6 1.8 2.8 1.6 4.7 0 6z')],
  'mrita': [Ink('M12 4l9 16H3z'), Ink('M12 10v4M12 17v.5')],
  'home': [Ink('M3 11l9-7 9 7'), Ink('M5 10v10h5v-6h4v6h5V10')],
  'nav_cal': [Ink('M4 5h16a1 1 0 0 1 1 1v14a1 1 0 0 1 -1 1h-16a1 1 0 0 1 -1 -1v-14a1 1 0 0 1 1 -1z'), Ink('M3 10h18M8 3v4M16 3v4')],
  'nav_marriage': [Ink('M5 5h14a2 2 0 0 1 2 2v12a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-12a2 2 0 0 1 2 -2z'), Ink('M3 10h18M8 3v4M16 3v4'), Ink('M12 12.6l1.1 2.2 2.4.3-1.8 1.7.5 2.4-2.2-1.2-2.2 1.2.5-2.4-1.8-1.7 2.4-.3z')],
  'nav_jotok': [Ink('M3.5 14a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0 -11 0z'), Ink('M9.5 14a5.5 5.5 0 1 0 11 0a5.5 5.5 0 1 0 -11 0z'), Ink('M7.5 5.5l1.5-2h6l1.5 2-4.5 3z')],
  'menu': [Ink('M4 6h16M4 12h16M4 18h16')],
  'logo': [Ink('M16 0h32a16 16 0 0 1 16 16v32a16 16 0 0 1 -16 16h-32a16 16 0 0 1 -16 -16v-32a16 16 0 0 1 16 -16z', fill: 0xFFFFF4DF, w: 0), Ink('M14 40a18 18 0 0 1 36 0z', fill: 0xFFF5B53D, w: 0), Ink('M32 22a18 18 0 0 1 18 18H32z', fill: 0xFF7F1D1D, w: 0), Ink('M10 40h44', fill: 0, line: 0xFF7F1D1D, w: 3.6), Ink('M32 9v6M18.5 14.5l3.6 3.6M45.5 14.5l-3.6 3.6', fill: 0, line: 0xFFE39A17, w: 3.6), Ink('M20 47h24M26 53h12', fill: 0, line: 0xFF7F1D1D, w: 3)],
  'pin': [Ink('M12 21s-6.5-6-6.5-11A6.5 6.5 0 0 1 18.5 10c0 5-6.5 11-6.5 11z'), Ink('M9.7 10a2.3 2.3 0 1 0 4.6 0a2.3 2.3 0 1 0 -4.6 0z')],
  'rise': [Ink('M3 18h18M7 18a5 5 0 0 1 10 0M12 3v6M9 6l3-3 3 3')],
  'set': [Ink('M3 18h18M7 18a5 5 0 0 1 10 0M12 3v6M9 6l3 3 3-3')],
  'back': [Ink('M15 5l-7 7 7 7')],
  'web': [Ink('M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0z'), Ink('M3 12h18M12 3c2.5 2.6 3.8 5.6 3.8 9s-1.3 6.4-3.8 9c-2.5-2.6-3.8-5.6-3.8-9S9.5 5.6 12 3z')],
  'chat': [Ink('M4 20l1.3-3.9A8 8 0 1 1 8 18.8z'), Ink('M9.2 8.6c.2-.4.5-.4.8-.4h.5c.2 0 .4.1.5.4l.6 1.4c.1.2 0 .5-.1.6l-.5.6c.6 1.1 1.5 2 2.7 2.6l.6-.6c.2-.2.4-.2.6-.1l1.4.6c.3.1.4.3.4.5v.5c0 .3 0 .6-.4.8-.6.4-1.4.5-2.2.2-2.4-.9-4.2-2.7-5-5-.3-.8-.2-1.6.1-2.1z')],
  'mail': [Ink('M5 5h14a2 2 0 0 1 2 2v10a2 2 0 0 1 -2 2h-14a2 2 0 0 1 -2 -2v-10a2 2 0 0 1 2 -2z'), Ink('M3.5 6.5 12 13l8.5-6.5')],
  'ext': [Ink('M9 6l6 6-6 6')],
  'all': [Ink('M5.5 4h3a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1 -1.5 1.5h-3a1.5 1.5 0 0 1 -1.5 -1.5v-3a1.5 1.5 0 0 1 1.5 -1.5z'), Ink('M15.5 4h3a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1 -1.5 1.5h-3a1.5 1.5 0 0 1 -1.5 -1.5v-3a1.5 1.5 0 0 1 1.5 -1.5z'), Ink('M5.5 14h3a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1 -1.5 1.5h-3a1.5 1.5 0 0 1 -1.5 -1.5v-3a1.5 1.5 0 0 1 1.5 -1.5z'), Ink('M15.5 14h3a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1 -1.5 1.5h-3a1.5 1.5 0 0 1 -1.5 -1.5v-3a1.5 1.5 0 0 1 1.5 -1.5z')],
  'emic': [Ink('M4 21h16'), Ink('M5 21v-7a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v7'), Ink('M5 16c1.2 1 2.5 1 3.5 0s2.3-1 3.5 0 2.3 1 3.5 0 2.3-1 3.5 0'), Ink('M12 12V9'), Ink('M12 4c1 1.2 1 2.3 0 3-1-.7-1-1.8 0-3z')],
  'gps': [Ink('M12 21s-6.5-6-6.5-11A6.5 6.5 0 0 1 18.5 10c0 5-6.5 11-6.5 11z'), Ink('M9.7 10a2.3 2.3 0 1 0 4.6 0a2.3 2.3 0 1 0 -4.6 0z')],
  'chev': [Ink('M6 9l6 6 6-6')],
};
