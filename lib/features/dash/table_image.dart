import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';

/*
 * "ছবি হিসেবে ডাউনলোড": তালিকা থেকে ক্লাবের লেটারহেডসহ রিপোর্টের ছবি (ওয়েবের DownloadTableImage)।
 * ছবি ১২৪০px চওড়া, লম্বায় তালিকা যতটুকু।
 */

const _navy = Color(0xFF1B2559), _brand = Color(0xFF3742FA), _gold = Color(0xFFE0A526), _ink = Color(0xFF1C1B2E), _body = Color(0xFF3D3B55), _muted = Color(0xFF6B6A80);
const reportRed = Color(0xFFC0392B), reportGreen = Color(0xFF047857), reportNavy = _navy;

class ReportCol {
  const ReportCol(this.label, {this.w = 1, this.right = false, this.c});

  final String label;
  final double w;
  final bool right;
  final Color? c;
}

class ReportSection {
  const ReportSection({required this.cols, required this.rows, this.heading = '', this.note = '', this.totals, this.empty = 'কোনো তথ্য নেই', this.banner});

  final String heading, note, empty;
  final List<ReportCol> cols;
  final List<List<String>> rows;
  final List<String>? totals;

  /// পুরো চওড়ার শিরোনাম-পট্টি ও অঙ্ক: (নাম, মান, রং)
  final (String, List<(String, String, Color)>)? banner;
}

Widget _t(String t, {double s = 16, int w = 400, Color c = _ink, TextAlign? align, int? max = 1}) => T(t, s: s, lh: s * 1.5, w: w, c: c, align: align, max: max);

class ReportPaper extends StatelessWidget {
  const ReportPaper({super.key, required this.title, required this.sections, required this.number, this.sub = '', this.who = ''});

  final String title, sub, number, who;
  final List<ReportSection> sections;

  Widget _row(ReportSection s, List<String> cells, {Color? bg, int w = 400, Color? c, double size = 15}) => Container(
        height: 44,
        decoration: BoxDecoration(color: bg, border: const Border(bottom: BorderSide(color: Color(0xFFE2E5F0)))),
        child: hs([
          for (final (i, col) in s.cols.indexed)
            Expanded(
              flex: (col.w * 100).round(),
              child: Padding(padding: pd(14), child: _t(i < cells.length ? cells[i] : '', s: size, w: w, c: c ?? col.c ?? _ink, align: col.right ? TextAlign.right : null)),
            ),
        ]),
      );

  Widget _table(ReportSection s, int i, bool pair) => vs([
        if (s.heading.isNotEmpty)
          SizedBox(
            height: 54,
            child: hs([
              box(Center(child: _t(bn(i + 1), w: 700, c: Colors.white)), w: 30, h: 30, r: 8, bg: _brand),
              ex(_t(s.heading, s: pair ? 19 : 21, w: 700, c: _navy)),
              if (s.note.isNotEmpty) _t(s.note, s: pair ? 13 : 15, c: _muted),
            ], gap: 14),
          ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10)),
          foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFCFD4E6))),
          child: vs([
            _row(s, [for (final c in s.cols) c.label], bg: _navy, w: 700, c: Colors.white),
            if (s.rows.isEmpty) SizedBox(height: 44, child: Center(child: _t(s.empty, c: _muted))),
            for (final (k, r) in s.rows.indexed) _row(s, r, bg: k.isOdd ? const Color(0xFFF7F8FC) : Colors.white, size: pair ? 15 : 16),
            if (s.totals != null) _row(s, s.totals!, bg: const Color(0xFFEEF0FF), w: 700, c: _navy, size: pair ? 15 : 16),
          ]),
        ),
        gapH(30),
      ]);

  Widget _banner((String, List<(String, String, Color)>) b) => Container(
        height: 70,
        margin: po(b: 22),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: const Color(0xFFF4F6FD), borderRadius: BorderRadius.circular(12)),
        child: hs([
          Container(width: 6, color: _navy),
          gapW(18),
          ex(_t(b.$1, s: 19, w: 700, c: _navy)),
          for (final (i, (l, v, c)) in b.$2.indexed) ...[
            if (i > 0) Container(width: 1, height: 42, color: const Color(0xFFDFE3F1)),
            SizedBox(
              width: 190,
              child: Padding(
                padding: po(r: 20),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [_t(l, s: 13, c: _muted), _t(v, s: 19, w: 700, c: c)]),
              ),
            ),
          ],
        ], x: CrossAxisAlignment.center),
      );

  @override
  Widget build(BuildContext context) {
    const white = Colors.white, dim = Color(0xD9FFFFFF), grad = LinearGradient(colors: [_navy, _brand]);
    final pair = sections.length > 1;
    final now = uiNow().toUtc();
    final facts = [('স্মারক নং', number), ('তৈরির সময়', '${dateBn(now, Df.dMLy)}, ${dateBn(now, Df.hm)}'), ('প্রস্তুতকারী', who.isEmpty ? '—' : who), ('উৎস', 'rbcweb.site')];
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 1240,
        color: white,
        padding: pa(28),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: _navy, width: 1.5)),
          padding: pa(2.5),
          child: Container(
            decoration: BoxDecoration(border: Border.all(color: _gold, width: .75)),
            padding: pa(4),
            child: vs([
              Container(
                height: 140,
                decoration: const BoxDecoration(gradient: grad),
                padding: pd(24),
                child: hs([
                  Container(
                    width: 100,
                    height: 100,
                    padding: pa(4),
                    decoration: BoxDecoration(color: white, borderRadius: BorderRadius.circular(14)),
                    child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/images/club_logo.jpg', fit: BoxFit.cover)),
                  ),
                  ex(vs([
                    _t('রূপসী বাংলা ক্লাব', s: 34, w: 700, c: white),
                    _t('RUPASHI BANGLA CLUB  ·  ESTD. 2015', s: 15, w: 600, c: dim),
                    _t('একটি সামাজিক উন্নয়নমূলক সংগঠন', s: 15, c: const Color(0xBFFFFFFF)),
                  ], gap: 2)),
                  vs([
                    _t('কাদিরদী, বোয়ালমারী, ফরিদপুর', s: 17, c: white),
                    _t('rupashi.bangla.club@gmail.com', s: 15, c: dim),
                    _t('rbcweb.site', s: 15, c: dim),
                  ], gap: 4, x: CrossAxisAlignment.end),
                ], gap: 24),
              ),
              Container(height: 4, color: _gold),
              Container(
                height: 44,
                color: const Color(0xFFF4F6FD),
                padding: pd(28),
                child: hs([ex(_t('স্মারক নং: $number', c: _body)), _t('তারিখ: ${dateBn(now, Df.dMLy)}', c: _body)]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 22, 28, 18),
                child: vs([
                  hs([
                    Container(width: 5, height: 32, color: _gold),
                    ex(_t(title, s: 26, w: 700, c: _navy)),
                    if (sub.isNotEmpty) box(_t(sub, s: 17, w: 700, c: reportRed), bg: const Color(0xFFFDECEA), r: 99, p: pd(20, 6)),
                  ], gap: 13),
                  gapH(24),
                  for (var i = 0; i < sections.length; i += pair ? 2 : 1) ...[
                    if (sections[i].banner != null) _banner(sections[i].banner!),
                    if (!pair)
                      _table(sections[i], i, false)
                    else
                      hs([ex(_table(sections[i], i, true)), ex(i + 1 < sections.length ? _table(sections[i + 1], i + 1, true) : const SizedBox())], gap: 28, x: top),
                  ],
                  Container(
                    height: 70,
                    decoration: BoxDecoration(color: const Color(0xFFF6F7FC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFDFE3F1))),
                    padding: pd(16),
                    child: hs([
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _brand, width: 2)),
                        child: const Center(child: Ic('check', size: 22, c: _brand)),
                      ),
                      for (final (k, v) in facts) ex(vs([_t(k, s: 12, c: _muted), _t(v, s: 14, w: 600)])),
                    ], gap: 20),
                  ),
                  gapH(18),
                  _t('স্বয়ংক্রিয় সিস্টেমে প্রস্তুতকৃত — স্বাক্ষরের প্রয়োজন নেই। অনিচ্ছাকৃত কোনো ভুল-ত্রুটি থাকলে ক্ষমাসুন্দর দৃষ্টিতে দেখে ক্লাব কর্তৃপক্ষকে অবহিত করার বিনীত অনুরোধ রইল।', s: 13, c: _muted, align: TextAlign.center, max: 2),
                ]),
              ),
              Container(height: 4, color: _gold),
              Container(height: 36, decoration: const BoxDecoration(gradient: grad), child: Center(child: _t('“চলবো মোরা একসাথে, জয় করব মানবতাকে”', c: white))),
            ]),
          ),
        ),
      ),
    );
  }
}

Widget gapW(double w) => SizedBox(width: w);

/// "ছবি হিসেবে ডাউনলোড" বোতাম: রিপোর্ট খুলে দেখায়, সেখান থেকে শেয়ার, নামানো ও প্রিন্ট
class ReportButton extends StatelessWidget {
  const ReportButton({super.key, required this.title, required this.sections, this.sub = '', this.label = 'ছবি হিসেবে ডাউনলোড'});

  final String title, sub, label;
  final List<ReportSection> Function() sections;

  @override
  Widget build(BuildContext context) => Btn.soft(label, icon: 'download', iconSize: 16, onTap: () async {
        final parts = sections();
        if (!parts.any((p) => p.rows.isNotEmpty)) return notifyError('তালিকায় কিছু নেই');
        final number = 'আরবিসি/রিপোর্ট/${bnDigits(todayIso().replaceAll('-', ''))}-${bnDigits(1000 + math.Random().nextInt(9000))}';
        await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ReportPreview(title: title, sub: sub, sections: parts, number: number)));
      });
}

class ReportPreview extends StatefulWidget {
  const ReportPreview({super.key, required this.title, required this.sub, required this.sections, required this.number});

  final String title, sub, number;
  final List<ReportSection> sections;

  @override
  State<ReportPreview> createState() => _ReportPreviewState();
}

class _ReportPreviewState extends State<ReportPreview> {
  final _node = GlobalKey();
  bool _saved = false;

  void _record(String _) {
    if (_saved) return;
    _saved = true;
    final s = widget.sections;
    J part(ReportSection p) => {'heading': p.heading, 'columns': [for (final c in p.cols) c.label], 'rows': p.rows, 'totals': p.totals};
    saveDocument({'type': 'report', 'number': widget.number, 'title': widget.title, 'summary': widget.sub, 'data': s.length == 1 ? part(s.first) : {'sections': s.map(part).toList()}}).catchError((_) {
      _saved = false;
    });
  }

  @override
  Widget build(BuildContext context) => WebScreen(
        title: 'রিপোর্ট প্রস্তুত',
        subtitle: widget.title,
        foot: box(
          ExportBar(node: _node, title: '${widget.title} — রূপসী বাংলা ক্লাব', fileBase: niceFileName(widget.title, detail: widget.sub), onDone: _record),
          bg: C.surface,
          border: topLine(),
          p: po(l: 16, r: 16, t: 12, b: 12 + MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          SingleChildScrollView(
            child: paperFrame(FittedBox(
              fit: BoxFit.fitWidth,
              child: Shot(key: _node, child: ReportPaper(title: widget.title, sub: widget.sub, sections: widget.sections, number: widget.number, who: MeStore.now.value?.name ?? '')),
            )),
          ),
        ],
      );
}
