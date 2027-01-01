import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

const _ink = Color(0xFF111111), _soft = Color(0xFF333333);

/// প্রণামীর রশিদ: থার্মাল প্রিন্টারের (৮০ মিমি) মতো নকশা; একটি জমার সব তথ্য ও এ পর্যন্ত পুরো ইতিহাস।
class ReceiptPaper extends StatelessWidget {
  const ReceiptPaper(this.r, {super.key, this.node});

  final J r;
  final GlobalKey? node;

  /// ফেরত: সার্ভারের হিসাব, না থাকলে দিলেন − জমা
  static double _change(J x) {
    if (x['change'] != null) return numOf(x['change']);
    final v = numOf(x['given']) - numOf(x['amount']);
    return v > 0 ? v : 0;
  }

  static String _tk(Object? n) => tk(n).replaceAll('\u00A0', '').replaceAll(' ', '');
  static Widget _t(String s, {double size = 12.5, int w = 400, Color c = _ink, TextAlign? align}) => pt(s, s: size, k: 1.45, w: w, c: c, align: align);
  static Widget _small(String s, {TextAlign? align}) => _t(s, size: 11, c: _soft, align: align);
  static Widget _center(Widget child) => Center(child: child);

  @override
  Widget build(BuildContext context) {
    final p = r['payment'] is Map ? mapOf(r['payment']) : null;
    final person = mapOf(r['person']);
    final minus = p != null && numOf(p['amount']) < 0;
    final due = numOf(p?['due']);
    Widget row(String l, String v, {bool bold = false, double? vs_}) =>
        hs([ex(_t(l, w: bold ? 700 : 400)), _t(v, w: bold ? 700 : 400, size: vs_ ?? 12.5)], gap: 8, x: top);
    final rule = Padding(padding: pd(0, 8), child: const _DashLine(Color(0xFF555555), 4, 3));
    Widget line(double a, double z) => Container(height: 1, margin: po(t: a, b: z), color: _ink);
    return Shot(
      key: node,
      child: Container(
        width: 302,
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
        child: vs([
          _t('রূপসী বাংলা ক্লাব', size: 17, w: 700, align: TextAlign.center),
          _t(str(r['event']), size: 13.5, w: 700, align: TextAlign.center),
          if (truthy(r['place'])) _small(str(r['place']), align: TextAlign.center),
          gapH(6),
          _center(box(_t(minus ? 'সংশোধনের রশিদ' : 'প্রণামীর রশিদ', w: 700), bd: _ink, p: pd(10, 1))),
          rule,
          if (p != null) row('রশিদ নং: ${bnDigits(r['no'])}', '${dateBn(p['date'], Df.dmy)} ${dateBn(p['at'], Df.hm)}'),
          gapH(4),
          TR([
            sp('নাম: ', s: 11, c: _soft),
            b(str(person['name']), s: 14),
            if (truthy(person['group'])) sp(' (${person['group']})', s: 11, c: _soft),
          ], s: 12.5, lh: 18.2, c: _ink),
          rule,
          row('ধার্য', _tk(r['fixed'])),
          if (p != null) ...[
            row('আগে দিয়েছেন', _tk(p['paidBefore'])),
            row(minus ? 'এবার বিয়োগ' : 'এবার দিলেন', '${minus ? '−' : ''}${_tk(numOf(p['amount']).abs())}', bold: true),
            line(3, 3),
            row('মোট দিয়েছেন', _tk(p['paidAfter']), bold: true),
            row(due > 0 ? 'বাকি' : 'অবস্থা', due > 0 ? _tk(due) : '✓ পরিশোধিত', bold: true),
            if (numOf(p['given']) > 0)
              box(
                vs([
                  _t('নগদ লেনদেন', size: 11, w: 700, align: TextAlign.center),
                  gapH(3),
                  row('হাতে দিলেন', _tk(p['given'])),
                  row('এবারের জমা', '− ${_tk(p['amount'])}'),
                  line(4, 3),
                  row('ফেরত দেওয়া হলো', _tk(_change(p)), bold: true, vs_: 15.5),
                ]),
                mg: po(t: 7),
                bd: _ink,
                r: 6,
                bg: const Color(0xFFF3F3F3),
                p: const EdgeInsets.fromLTRB(8, 5, 8, 6),
              ),
            if (truthy(p['note'])) Padding(padding: po(t: 4), child: _small('নোট: ${p['note']}')),
            rule,
            hs([ex(_t('জমা নিলেন')), fx(_t(truthy(p['holder']) ? str(p['holder']) : '—', w: 700))], gap: 8, x: top),
            if (truthy(p['by']) && p['by'] != p['holder']) _small('লিখেছেন: ${p['by']}'),
          ],
          if (maps(r['history']).isNotEmpty) ...[
            rule,
            _t('জমার ইতিহাস', w: 700),
            gapH(2),
            for (final (i, h) in maps(r['history']).indexed) ...[
              if (i > 0) const _DashLine(Color(0xFFBBBBBB), 1, 2),
              Padding(
                padding: pd(0, 3),
                child: vs([
                  hs([
                    ex(_t('${bn(i + 1)}. ${dateBn(h['date'], Df.dmy)} ${dateBn(h['at'], Df.hm)}', size: 11.5, w: p != null && idOf(h) == idOf(p) ? 700 : 400)),
                    _t('${numOf(h['amount']) < 0 ? '−' : ''}${_tk(numOf(h['amount']).abs())}', size: 11.5, w: p != null && idOf(h) == idOf(p) ? 700 : 400),
                  ], gap: 8),
                  () {
                    final sub = joinParts([h['holder'], if (numOf(h['given']) > 0) ...['দিলেন ${_tk(h['given'])}', 'ফেরত ${_tk(_change(h))}']]);
                    return sub.isEmpty ? const SizedBox() : Padding(padding: po(l: 13), child: _t(sub, size: 10.5, c: const Color(0xFF444444)));
                  }(),
                ]),
              ),
            ],
          ],
          rule,
          _t('আপনার প্রণামীর জন্য ধন্যবাদ', w: 700, align: TextAlign.center),
          _small('${truthy(r['list']) && r['list'] != r['event'] ? '${r['list']} · ' : ''}ছাপা: ${dateBn(r['printedAt'] ?? uiNow().toUtc(), Df.dmyt)}', align: TextAlign.center),
          _small('rbcweb.site', align: TextAlign.center),
        ]),
      ),
    );
  }
}

class _DashLine extends StatelessWidget {
  const _DashLine(this.c, this.on, this.off);

  final Color c;
  final double on, off;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(double.infinity, 1), painter: _DashLinePainter(c, on, off));
}

class _DashLinePainter extends CustomPainter {
  _DashLinePainter(this.c, this.on, this.off);

  final Color c;
  final double on, off;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = c;
    for (var x = 0.0; x < size.width; x += on + off) {
      canvas.drawRect(Rect.fromLTWH(x, 0, x + on > size.width ? size.width - x : on, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_DashLinePainter old) => old.c != c;
}

/// রশিদ দেখা, ছবি/PDF নামানো, শেয়ার ও প্রিন্ট
class ReceiptSheet extends StatefulWidget {
  const ReceiptSheet({super.key, required this.load, required this.onClose});

  final Future<J> Function() load;
  final VoidCallback onClose;

  @override
  State<ReceiptSheet> createState() => _ReceiptSheetState();
}

class _ReceiptSheetState extends State<ReceiptSheet> {
  final _node = GlobalKey();
  J? _r;
  String _err = '', _busy = '';

  @override
  void initState() {
    super.initState();
    widget.load().then((x) {
      if (mounted) setState(() => _r = x);
    }).catchError((Object e) {
      if (mounted) setState(() => _err = errText(e));
    });
  }

  Future<void> _act(String what) async {
    final name = str(mapOf(_r!['person'])['name']);
    setState(() => _busy = what);
    try {
      await exportShot(
        what,
        _node,
        fileBase: 'প্রণামী-রশিদ-$name-${truthy(_r!['no']) ? _r!['no'] : 'সারাংশ'}',
        title: '$name · প্রণামীর রশিদ',
        text: '${_r!['event']}: $name-এর প্রণামীর রশিদ',
        page: PageSize.receipt,
      );
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Widget _btn(String k, String label, {bool primary = false}) {
    final tap = _r == null || _busy.isNotEmpty ? null : () => _act(k);
    final text = _busy == k ? '…' : label;
    return primary ? Btn(text, onTap: tap, s: 14, p: pd(8, 10)) : Btn.soft(text, onTap: tap, s: 14, p: pd(8, 10));
  }

  @override
  Widget build(BuildContext context) => Sheet(
        onClose: widget.onClose,
        title: 'প্রণামীর রশিদ',
        footer: grid([
          _btn('share-png', 'ছবি শেয়ার', primary: true),
          _btn('share-pdf', 'PDF শেয়ার'),
          _btn('png', 'ছবি (PNG)'),
          _btn('pdf', 'PDF নামান'),
          _btn('print', 'প্রিন্ট'),
        ]),
        child: box(
          Center(
            child: _err.isNotEmpty
                ? Padding(padding: pd(0, 40), child: T(_err, s: 14, c: tw('rose', 600), align: TextAlign.center))
                : _r == null
                    ? const Skel(h: 384, w: 302, r: 4)
                    : FittedBox(fit: BoxFit.scaleDown, child: box(ReceiptPaper(_r!, node: _node), shadow: shadowLg)),
          ),
          bg: C.lineA(.35),
          r: 12,
          p: pd(4, 16),
        ),
      );
}
