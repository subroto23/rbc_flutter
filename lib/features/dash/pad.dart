import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';

/*
 * ক্লাবের প্যাড (A4, ৭৯৪×১১২৩px): নোটিশ, আর যেকোনো তালিকার "প্যাডে ডাউনলোড"।
 * নকশা ওয়েবের LetterPad ও PadExportDialog-এর সমান।
 */

const _navy = Color(0xFF1B2559), _gold = Color(0xFFC8A24A), _ink = Color(0xFF1C2233), _soft = Color(0xFF5B6477);
const padW = 794.0, padH = 1123.0;

Widget _p(String t, {double s = 12.5, double k = 1.45, int w = 400, Color c = _ink, TextAlign? align, int? max}) => T(t, s: s, lh: s * k, w: w, c: c, align: align, max: max);

/// "২ ডিসেম্বর ২০২৬, বুধবার"
String bnLongDate(String iso) {
  final t = DateTime.tryParse(iso) ?? DateTime.parse(todayIso());
  const week = ['সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার', 'শুক্রবার', 'শনিবার', 'রবিবার'];
  return '${bnDigits(t.day)} ${monthsBn[t.month - 1]} ${bnDigits(t.year)}, ${week[t.weekday - 1]}';
}

/// লেটারহেড, নং-তারিখ, লেখা ও নিচের বাণী। [height] null হলে লেখা যতটুকু, পাতাও ততটুকু।
class LetterPad extends StatelessWidget {
  const LetterPad({super.key, required this.number, required this.date, required this.child, this.height = padH, this.watermark = true, this.bodyKey});

  final String number, date;
  final Widget child;
  final double? height;
  final bool watermark;
  final Key? bodyKey;

  @override
  Widget build(BuildContext context) {
    const logo = AssetImage('assets/images/club_logo.jpg');
    const white = Colors.white;
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 10),
      child: Stack(children: [
        if (watermark) const Positioned.fill(child: Center(child: Opacity(opacity: .06, child: Image(image: logo, width: 420)))),
        height == null ? SizedBox(width: double.infinity, child: child) : Positioned.fill(key: bodyKey, child: child),
      ]),
    );
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: padW,
        height: height,
        color: white,
        padding: pd(24, 26),
        child: Container(
          decoration: const BoxDecoration(color: Color(0xFF0C0C54)),
          padding: pa(1),
          child: Container(
            decoration: BoxDecoration(color: white, border: Border.all(color: const Color(0xFF5883F4), width: 3)),
            padding: pa(10),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: const Color(0xFF3742FA),
                padding: po(r: 18),
                child: hs([
                  const ColoredBox(color: white, child: Image(image: logo, width: 100, height: 100, fit: BoxFit.contain)),
                  vs([
                    _p('রূপসী বাংলা ক্লাব', s: 30, k: 1.25, c: white),
                    _p('Rupashi Bangla Club', s: 17, k: 1.4, c: white),
                    _p('Estd: 2015', s: 17, k: 1.4, c: white),
                  ], x: left),
                  Container(width: 2, height: 70, color: white),
                  vs([
                    _p('কাদিরদী, বোয়ালমারী, ফরিদপুর', s: 17, k: 1.4, c: white),
                    _p('Kadirdi, Boalmari, Faridpur', s: 17, k: 1.4, c: white),
                    _p('rupashi.bangla.club@gmail.com', s: 17, k: 1.4, c: white),
                  ], x: left),
                ], m: MainAxisAlignment.spaceBetween),
              ),
              Container(
                color: const Color(0xFF0312B5),
                padding: pd(5, 6),
                child: hs([_p('নংঃ $number', s: 19, k: 1.5, c: white), _p('তারিখঃ ${bnLongDate(date)}', s: 19, k: 1.5, c: white)], m: MainAxisAlignment.spaceAround),
              ),
              height == null ? body : Expanded(child: body),
              Container(color: const Color(0xFF3742FA), padding: pa(10), child: _p('“চলবো মোরা একসাথে, জয় করব মানবতাকে”', s: 24, k: 1.5, c: white, align: TextAlign.center)),
            ]),
          ),
        ),
      ),
    );
  }
}

class PadCol {
  const PadCol(this.label, {this.right = false, this.nowrap = false});

  final String label;
  final bool right, nowrap;
}

/// প্যাডে বসানোর তালিকা
class PadData {
  const PadData({required this.cols, required this.rows, this.heading = '', this.summary = const [], this.totals, this.rowClass = const [], this.running, this.legend = ''});

  final String heading, legend;
  final List<PadCol> cols;
  final List<List<String>> rows;

  /// (নাম, মান, ধরন: hl/ok/due)
  final List<(String, String, String)> summary;
  final List<String>? totals;

  /// সারির ধরন: hl, ok, part, due
  final List<String> rowClass;

  /// শেষ কলামের অঙ্ক; পাতার শেষে "পরবর্তী পাতায় নীত", শুরুতে "পূর্ববর্তী পাতা থেকে আনীত"
  final List<num>? running;
}

/// সারির উচ্চতা ধরে পাতা ভাগ: প্রতি পাতায় নিচের লাইনের (জের বা মোট) জায়গা থাকে।
List<(int, int)> planPages({required double height, required double top, required double thead, required double carry, required double foot, required double meta, required List<double> rows}) {
  final reserve = math.max(carry, foot);
  final out = <(int, int)>[];
  var i = 0;
  do {
    final avail = height - meta - thead - 10 - (out.isEmpty ? top : carry);
    var used = 0.0;
    var j = i;
    while (j < rows.length && used + rows[j] <= avail - reserve) {
      used += rows[j++];
    }
    if (j == i && i < rows.length) j = i + 1;
    out.add((i, j));
    i = j;
  } while (i < rows.length);
  return out;
}

/// "প্যাডে ডাউনলোড" বোতাম: সময় বেছে নিলে ক্লাবের প্যাডে সাজানো পাতা খোলে
class PadButton extends StatefulWidget {
  const PadButton({super.key, required this.title, required this.load, this.from = '', this.to = '', this.note = '', this.range = true, this.label = 'প্যাডে ডাউনলোড'});

  final String title, from, to, note, label;
  final Future<PadData> Function(String from, String to) load;
  final bool range;

  @override
  State<PadButton> createState() => _PadButtonState();
}

class _PadButtonState extends State<PadButton> {
  bool _open = false;

  void _go(String from, String to) {
    if (_open) setState(() => _open = false);
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PadPreview(title: widget.title, note: widget.note, load: widget.load, from: from, to: to, range: widget.range)));
  }

  @override
  Widget build(BuildContext context) => vs([
        Btn.soft(widget.label, icon: 'download', iconSize: 16, p: pd(8, 12), onTap: () => widget.range ? setState(() => _open = true) : _go('', '')),
        if (_open)
          RangeSheet(
            title: 'ক্লাবের প্যাডে ডাউনলোড',
            from: widget.from,
            to: widget.to,
            apply: 'প্যাড তৈরি করুন',
            foot: 'প্রতিটি পাতায় ক্লাবের প্যাড, জলছাপ লোগো, কে ও কখন ডাউনলোড করেছেন লেখা থাকবে। ডাউনলোডের রেকর্ড “সংরক্ষিত ডকুমেন্ট”-এ জমা হয়।',
            onClose: () => setState(() => _open = false),
            onApply: _go,
          ),
      ]);
}

class PadPreview extends StatefulWidget {
  const PadPreview({super.key, required this.title, required this.load, this.from = '', this.to = '', this.note = '', this.range = true});

  final String title, from, to, note;
  final Future<PadData> Function(String from, String to) load;
  final bool range;

  @override
  State<PadPreview> createState() => _PadPreviewState();
}

class _PadPreviewState extends State<PadPreview> {
  final _shot = GlobalKey(), _body = GlobalKey(), _top = GlobalKey(), _table = GlobalKey(), _carry = GlobalKey(), _foot = GlobalKey(), _legend = GlobalKey(), _meta = GlobalKey();
  final _at = dateBn(uiNow().toUtc(), Df.dMLyt);
  final _number = 'RBC/REP/${todayIso().replaceAll('-', '')}-${'${uiNow().millisecondsSinceEpoch}'.substring(9)}';
  PadData? _data;
  Object? _error;
  List<(int, int)>? _pages;
  List<double> _widths = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final data = await widget.load(widget.from, widget.to);
      if (!mounted) return;
      setState(() => _data = data);
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// আড়ালে একবার সাজিয়ে প্রতিটি সারির আসল উচ্চতা নেওয়া হয়, তাই লম্বা বিবরণও কাটা পড়ে না।
  void _measure() {
    final d = _data;
    final table = _table.currentContext?.findRenderObject();
    if (!mounted || d == null || table is! RenderTable) return;
    double h(GlobalKey k) => (k.currentContext?.findRenderObject() as RenderBox?)?.size.height ?? 0;
    setState(() {
      _widths = [for (var c = 0; c < d.cols.length; c++) _cellWidth(table, c)];
      _pages = planPages(
        height: h(_body),
        top: h(_top),
        thead: table.getRowBox(0).height,
        carry: d.running == null ? 0 : h(_carry),
        foot: (d.totals == null ? 0 : h(_foot)) + h(_legend),
        meta: h(_meta) + 6,
        rows: [for (var i = 0; i < d.rows.length; i++) table.getRowBox(i + 1).height],
      );
    });
  }

  double _cellWidth(RenderTable t, int c) {
    final row = t.row(0).toList();
    double x(int i) => i < row.length ? (row[i].parentData! as BoxParentData).offset.dx : t.size.width;
    return x(c + 1) - x(c);
  }

  bool get _dense => (_data?.rows.length ?? 0) > 30;
  String get _period => rangeLabel(widget.from, widget.to, exact: true);

  Widget _head(PadData d) => vs([
        Padding(
          padding: po(b: 12),
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
            Container(
              width: double.infinity,
              padding: po(b: 8),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _navy, width: 2))),
              child: vs([
                _p(d.heading.isEmpty ? widget.title : d.heading, s: _dense ? 18 : 20, k: 1.5, w: 700, c: _navy, align: TextAlign.center),
                TR([
                  if (widget.range) ...[sp('সময়কাল: '), b(_period, c: _navy), sp(' · ')],
                  sp('${widget.note.isEmpty ? '' : '${widget.note} · '}মোট ${bn(d.rows.length)}টি'),
                ], s: 12.5, lh: 19, c: _soft, align: TextAlign.center),
              ], gap: 3),
            ),
            Positioned(bottom: -4, child: box(null, w: 64, h: 8, r: 4, bg: _gold)),
          ]),
        ),
        if (d.summary.isNotEmpty)
          Padding(
            padding: po(b: 12),
            child: grid([
              for (final (l, v, cls) in d.summary)
                () {
                  final hl = cls == 'hl';
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      decoration: BoxDecoration(
                        color: hl ? _navy : const Color(0xFFFAFBFE),
                        border: Border(
                          left: BorderSide(color: hl ? _gold : const Color(0xFF9AA6C9), width: 3),
                          top: BorderSide(color: hl ? _navy : const Color(0xFFE0E4EE)),
                          right: BorderSide(color: hl ? _navy : const Color(0xFFE0E4EE)),
                          bottom: BorderSide(color: hl ? _navy : const Color(0xFFE0E4EE)),
                        ),
                      ),
                      padding: pd(_dense ? 6 : 9, _dense ? 4 : 6),
                      child: vs([
                        _p(l, s: 10.5, k: 1.6, c: hl ? const Color(0xFFCFD6EA) : _soft, max: 1),
                        _p(v, s: _dense ? 13 : 15, k: 1.5, w: 700, c: hl ? Colors.white : cls == 'ok' ? const Color(0xFF1F7A45) : cls == 'due' ? const Color(0xFFB42318) : _navy, max: 1),
                      ]),
                    ),
                  );
                }(),
            ], cols: 4, gap: 8),
          ),
      ]);

  Widget _cell(String text, int i, {Color c = _ink, int w = 400, double? s, double? y}) {
    final col = _data!.cols[i], d = _dense;
    return Padding(
      padding: pd(d ? 6 : 8, y ?? (d ? 2 : 5)),
      child: Text(
        text,
        softWrap: !(col.nowrap || col.right),
        textAlign: col.right ? TextAlign.right : i == 0 ? TextAlign.center : TextAlign.left,
        style: ts(s ?? (d ? 10.5 : 12.5), lh: (s ?? (d ? 10.5 : 12.5)) * (d ? 1.3 : 1.45), w: w, c: i == 0 && c == _ink ? const Color(0xFF7A8396) : c),
      ),
    );
  }

  Map<int, TableColumnWidth> get _cols => {
        for (var i = 0; i < _data!.cols.length; i++)
          i: _widths.isNotEmpty
              ? FixedColumnWidth(_widths[i])
              : i == 0 || _data!.cols[i].nowrap || _data!.cols[i].right
                  ? const IntrinsicColumnWidth()
                  : const FlexColumnWidth(),
      };

  TableRow get _header => TableRow(decoration: const BoxDecoration(color: _navy), children: [for (var i = 0; i < _data!.cols.length; i++) _cell(_data!.cols[i].label, i, c: Colors.white, w: 600, s: _dense ? 10.5 : 12, y: _dense ? 4 : 7)]);

  TableRow _row(int n, int k) {
    final d = _data!, cls = n < d.rowClass.length ? d.rowClass[n] : '';
    final bg = switch (cls) { 'ok' => const Color(0xFFE3F6EA), 'part' => const Color(0xFFFFF5DC), 'hl' => const Color(0xFFEEF0F8), _ => k.isOdd ? const Color(0xFFF6F8FC) : Colors.white };
    final mark = switch (cls) { 'ok' => const Color(0xFF1F9D55), 'part' => const Color(0xFFE0A526), 'due' => const Color(0xFFD9403A), 'hl' => _gold, _ => null };
    final row = d.rows[n];
    return TableRow(
      decoration: BoxDecoration(color: bg, border: Border(top: const BorderSide(color: Color(0xFFE4E8F1)), left: mark == null ? BorderSide.none : BorderSide(color: mark, width: 4))),
      children: [for (var i = 0; i < d.cols.length; i++) _cell(i < row.length ? row[i] : '', i, w: cls == 'hl' ? 700 : 400, c: cls == 'hl' ? _navy : cls == 'ok' ? const Color(0xFF0F5132) : _ink)],
    );
  }

  Widget _carryRow(String label, int upTo, {Key? key}) {
    final sum = _data!.running!.take(upTo).fold<num>(0, (a, v) => a + v);
    return Container(
      key: key,
      decoration: const BoxDecoration(color: Color(0xFFFBF6E7), border: Border(top: BorderSide(color: _gold))),
      padding: pd(8, _dense ? 3 : 5),
      child: hs([ex(_p(label, s: 12, w: 600, c: const Color(0xFF6B5310), align: TextAlign.right)), _p(taka(sum), s: 12, w: 600, c: const Color(0xFF6B5310))], gap: 16),
    );
  }

  Widget _totals({Key? key}) {
    final d = _data!;
    return Table(key: key, columnWidths: _cols, defaultVerticalAlignment: TableCellVerticalAlignment.middle, children: [
      TableRow(decoration: const BoxDecoration(color: _navy), children: [for (var i = 0; i < d.cols.length; i++) _cell(i < d.totals!.length ? d.totals![i] : '', i, c: Colors.white, w: 700, s: 13, y: 7)]),
    ]);
  }

  Widget _metaLine(int page, int pages, {Key? key}) {
    final me = MeStore.now.value, name = me?.name ?? '', mail = me?.email ?? '';
    return Container(
      key: key,
      padding: po(t: 8),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFD5DAE6)))),
      child: hs([
        ex(vs([
          TR([sp('ডাউনলোড করেছেন: '), b(name.isEmpty ? mail : name, c: _navy), if (name.isNotEmpty && mail.isNotEmpty) sp(' ($mail)')], s: 11, lh: 16.5, c: _soft),
          _p('সময়: $_at', s: 11, k: 1.5, c: _soft),
        ])),
        vs([
          box(_p('পৃষ্ঠা ${bn(page)} / ${bn(pages)}', s: 11, k: 1.5, w: 600, c: Colors.white), bg: _navy, r: 99, p: pd(10, 1)),
          _p('rbcweb.site', s: 11, k: 1.5, c: _soft),
        ], x: CrossAxisAlignment.end, gap: 2),
      ], gap: 12, x: CrossAxisAlignment.end),
    );
  }

  Widget _page(int i) {
    final d = _data!, pages = _pages!;
    final (a, z) = pages[i];
    final last = i == pages.length - 1, carry = d.running != null;
    return LetterPad(
      number: _number,
      date: todayIso(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (i == 0) _head(d),
        box(
          vs([
            Table(columnWidths: _cols, children: [_header]),
            if (i > 0 && carry) _carryRow('পূর্ববর্তী পাতা থেকে আনীত', a),
            if (d.rows.isEmpty)
              Padding(padding: pa(24), child: _p('এই সময়ে কোনো তথ্য নেই', align: TextAlign.center))
            else
              Table(columnWidths: _cols, children: [for (var n = a; n < z; n++) _row(n, n - a)]),
            if (!last && carry) _carryRow('পরবর্তী পাতায় নীত', z),
            if (last && d.totals != null) _totals(),
          ]),
          bd: const Color(0xFFD5DAE6),
          r: 6,
          clip: true,
        ),
        if (last && d.legend.isNotEmpty) Padding(padding: po(t: 8), child: _p(d.legend, s: 11, c: _soft)),
        const Spacer(),
        _metaLine(i + 1, pages.length),
      ]),
    );
  }

  Widget _measureBox(PadData d) => Offstage(
        child: MediaQuery.withNoTextScaling(
          child: UnconstrainedBox(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: padW,
              child: vs([
                LetterPad(number: _number, date: todayIso(), bodyKey: _body, child: const SizedBox()),
                Padding(
                  // প্যাডের ভেতরের চওড়া: ২৪+১+৩+১০+২৬, তালিকার বর্ডার ১
                  padding: pd(64),
                  child: vs([
                    KeyedSubtree(key: _top, child: _head(d)),
                    Padding(
                      padding: pd(1),
                      child: vs([
                        Table(key: _table, columnWidths: _cols, children: [
                          _header,
                          for (var n = 0; n < d.rows.length; n++) _row(n, n),
                          // মোটের লেখাও কলামের মাপে ধরা হয়
                          if (d.totals != null) TableRow(children: [for (var i = 0; i < d.cols.length; i++) _cell(i < d.totals!.length ? d.totals![i] : '', i, w: 700, s: 13)]),
                        ]),
                        if (d.running != null) _carryRow('পরবর্তী পাতায় নীত', d.rows.length, key: _carry),
                        if (d.totals != null) _totals(key: _foot),
                      ]),
                    ),
                    if (d.legend.isNotEmpty) Padding(key: _legend, padding: po(t: 8), child: _p(d.legend, s: 11)),
                    _metaLine(1, 1, key: _meta),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  void _record(String what) {
    final d = _data!, me = MeStore.now.value, format = what.endsWith('png') ? 'ছবি' : 'PDF';
    final heading = d.heading.isEmpty ? widget.title : d.heading;
    saveDocument({
      'type': 'report',
      'title': widget.range ? '${widget.title} ($_period)' : heading,
      'number': _number,
      'summary': '${bn(d.rows.length)}টি সারি · $format · ডাউনলোড: ${me?.name ?? ''}',
      'data': {
        'sections': [
          {'heading': '${widget.title} · $_period', 'columns': [for (final c in d.cols) c.label], 'rows': d.rows.take(500).toList(), 'totals': d.totals},
        ],
        'range': {'from': widget.from, 'to': widget.to},
        'format': format,
        'downloadedBy': {'name': me?.name ?? '', 'email': me?.email ?? ''},
        'at': DateTime.now().toUtc().toIso8601String(),
      },
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final d = _data, pages = _pages;
    final heading = d == null || d.heading.isEmpty ? widget.title : d.heading;
    return WebScreen(
      title: 'ক্লাবের প্যাডে ডাউনলোড',
      subtitle: widget.range ? '$heading · $_period' : heading,
      foot: pages == null
          ? null
          : box(
              ExportBar(node: _shot, title: heading, fileBase: niceFileName(heading, detail: widget.range ? _period : ''), page: PageSize.pad, onDone: _record),
              bg: C.surface,
              border: topLine(),
              p: po(l: 16, r: 16, t: 12, b: 12 + MediaQuery.paddingOf(context).bottom),
            ),
      children: [
        if (_error != null)
          loadFailed(_error!, _load)
        else if (pages == null) ...[
          const Skel(h: 420),
          if (d != null) _measureBox(d),
        ] else ...[
          Padding(padding: po(b: 12), child: T('${bn(d!.rows.length)}টি সারি · ${bn(pages.length)} পাতা', s: 14, c: C.muted)),
          SingleChildScrollView(
            child: paperFrame(FittedBox(
              fit: BoxFit.fitWidth,
              child: Shot(key: _shot, child: SizedBox(width: padW, child: vs([for (var i = 0; i < pages.length; i++) _page(i)]))),
            )),
          ),
        ],
      ],
    );
  }
}
