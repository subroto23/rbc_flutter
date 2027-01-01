import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/export.dart';
import 'package:rbc_flutter_professional/ui/format.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';

/*
 * ছাপার কাগজের মতো নথি (বিবরণী, সমাপনী রিপোর্ট)।
 * কাগজ সবসময় সাদা, A4 চওড়া (৭৯৪px); অন্ধকার থিমেও একই রং। ফোনে পর্দার মাপে ছোট হয়ে দেখায়, ছবি হয় আসল মাপে।
 */
/// কাগজের রং
class Pc {
  Pc._();

  static const ink = Color(0xFF16161D);
  static const muted = Color(0xFF5D5D6B);
  static const rule = Color(0xFFE3E3EA);
  static const brand = Color(0xFF2A2185);
  static const good = Color(0xFF0A7A25);
  static const bad = Color(0xFFC62828);
}

/// কাগজের লেখা (লাইনের উচ্চতা ১.৫)
Widget pt(String text, {double s = 13, double k = 1.5, int w = 400, Color c = Pc.ink, TextAlign? align, double? track}) => T(text, s: s, lh: s * k, w: w, c: c, align: align, track: track);

class Paper extends StatelessWidget {
  const Paper({super.key, required this.node, required this.children});

  final GlobalKey node;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.fitWidth,
        child: Shot(
          key: node,
          child: Container(width: 794, color: Colors.white, padding: const EdgeInsets.fromLTRB(40, 34, 40, 30), child: vs(children)),
        ),
      );
}

class PaperHead extends StatelessWidget {
  const PaperHead({super.key, required this.kind, required this.title, this.sub = '', this.right = ''});

  final String kind, title, sub, right;

  @override
  Widget build(BuildContext context) => Container(
        padding: po(b: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Pc.brand, width: 3))),
        child: hs([
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Pc.rule, width: 2),
              image: const DecorationImage(image: AssetImage('assets/images/club_logo.jpg'), fit: BoxFit.cover),
            ),
          ),
          ex(vs([
            pt('রূপসী বাংলা ক্লাব · কাদিরদী, বোয়ালমারী, ফরিদপুর', c: Pc.muted, track: .2),
            pt(title, s: 23, k: 1.25, w: 700),
            if (sub.isNotEmpty) Padding(padding: po(t: 2), child: pt(sub, c: Pc.muted)),
          ])),
          vs([
            box(pt(kind, s: 12.5, w: 700, c: Colors.white), bg: Pc.brand, r: 99, p: pd(12, 4)),
            if (right.isNotEmpty) Padding(padding: po(t: 6), child: pt(right, s: 11.5, c: Pc.muted)),
          ], x: CrossAxisAlignment.end),
        ], gap: 16),
      );
}

Widget paperSection(String title, {String note = '', required List<Widget> children}) => Padding(
      padding: po(t: 22),
      child: vs([
        Padding(
          padding: po(b: 8),
          child: hs([
            box(null, w: 4, h: 16, r: 2, bg: Pc.brand),
            pt(title, s: 16, w: 700),
            if (note.isNotEmpty) ex(pt(note, s: 12, c: Pc.muted)),
          ], gap: 10),
        ),
        ...children,
      ]),
    );

/// সংখ্যার টালি: (নাম, মান, ধরন good/bad/brand, নিচের কথা)
typedef Tile = (String, String, String, String);

Widget paperTiles(List<Tile> items) => grid([
      for (final (label, value, tone, foot) in items)
        box(
          vs([
            pt(label, s: 12, c: Pc.muted),
            pt(value, s: 21, w: 700, c: tone == 'good' ? Pc.good : tone == 'bad' ? Pc.bad : Pc.ink),
            if (foot.isNotEmpty) pt(foot, s: 11, c: Pc.muted),
          ]),
          bg: switch (tone) { 'good' => const Color(0xFFF1FAF3), 'bad' => const Color(0xFFFDF2F2), 'brand' => const Color(0xFFF3F2FD), _ => const Color(0xFFFAFAFC) },
          bd: Pc.rule,
          r: 12,
          p: pd(14, 10),
        ),
    ], cols: items.length < 3 ? items.length : 3, gap: 10);

class Col {
  const Col(this.h, {this.w, this.right = false, this.flex});

  final String h;
  final double? w, flex;
  final bool right;
}

/// সারির ঘরে String, TextSpan বা Widget দেওয়া যায়।
class PTable extends StatelessWidget {
  const PTable({super.key, required this.cols, required this.rows, this.foot});

  final List<Col> cols;
  final List<List<Object>> rows;
  final List<String>? foot;

  Widget _cell(Object v, int i, {double s = 13, int w = 400, Color c = Pc.ink}) {
    final align = cols[i].right ? TextAlign.right : TextAlign.left;
    return Padding(
      padding: pd(8, 6),
      child: switch (v) {
        final Widget x => x,
        final InlineSpan x => TR([x], s: s, lh: s * 1.5, w: w, c: c, align: align),
        _ => pt('$v', s: s, w: w, c: c, align: align),
      },
    );
  }

  @override
  Widget build(BuildContext context) => Table(
        columnWidths: {for (var i = 0; i < cols.length; i++) i: cols[i].w != null ? FixedColumnWidth(cols[i].w!) : FlexColumnWidth(cols[i].flex ?? (cols[i].right ? 1 : 1.7))},
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF0EFFA), border: Border(bottom: BorderSide(color: Pc.brand, width: 1.5))),
            children: [for (var i = 0; i < cols.length; i++) _cell(cols[i].h, i, s: 12, w: 700, c: Pc.brand)],
          ),
          for (var r = 0; r < rows.length; r++)
            TableRow(
              decoration: BoxDecoration(color: r.isOdd ? const Color(0xFFFAFAFC) : Colors.white, border: const Border(bottom: BorderSide(color: Pc.rule))),
              children: [for (var i = 0; i < cols.length; i++) _cell(rows[r][i], i)],
            ),
          if (foot != null)
            TableRow(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: Pc.ink, width: 1.5))),
              children: [for (var i = 0; i < cols.length; i++) _cell(foot![i], i, w: 700)],
            ),
        ],
      );
}

/// কাগজের ভেতরের ছোট আনুভূমিক বার
Widget miniBar(num value, num max, [Color c = Pc.brand]) => Padding(
      padding: pd(0, 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 7,
          color: const Color(0xFFECECF3),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(widthFactor: (value / (max == 0 ? 1 : max)).clamp(.02, 1).toDouble(), child: box(const SizedBox.expand(), bg: c, r: 99)),
        ),
      ),
    );

Widget signatures(List<String> names) => Padding(
      padding: po(t: 46),
      child: hs([
        for (final n in names)
          ex(Container(
            padding: po(t: 6),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: Pc.ink))),
            child: pt(n, s: 12.5, c: Pc.muted, align: TextAlign.center),
          )),
      ], gap: 28, x: top),
    );

Widget paperFoot(String text) => Container(
      margin: po(t: 26),
      padding: po(t: 10),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Pc.rule))),
      child: hs([ex(pt(text, s: 11, c: Pc.muted)), pt('rbcweb.site · তৈরি ${dateBn(uiNow().toUtc(), Df.dMLyt)}', s: 11, c: Pc.muted)], gap: 12),
    );

/// পর্দায় কাগজের চারপাশের ধূসর ঘর
Widget paperFrame(Widget paper, {double p = 8}) => box(box(paper, r: 4, clip: true, shadow: shadowLg), bg: C.lineA(.35), r: 8, p: pa(p));
