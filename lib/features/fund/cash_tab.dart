import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/*
 * ক্যাশ ও বাকি: কার হাতে কত ও তাঁর বিবরণী, ক্যাশ গুনে মেলানো (ম্যানেজার), দোকানের বাকি ও শোধ, কে কত পাবে, মেলানোর ইতিহাস।
 * ম্যানেজার সবারটা দেখেন; সহকারী শুধু নিজের বিবরণী।
 */
class CashTab extends StatefulWidget {
  const CashTab({super.key, required this.scope});

  final FundScope scope;

  @override
  State<CashTab> createState() => _CashTabState();
}

class _CashTabState extends State<CashTab> {
  String _statementOf = '';
  J? _checkOf;

  Color get _orange => tone('orange', 700, 300);
  Color get _green => tone('emerald');
  Color get _red => tw('rose', 600);

  Widget _stat(String label, String value, [Color? c]) => box(
        vs([T(label, s: 11, w: 500, c: C.muted, max: 1), T(value, s: 18, w: 700, c: c, max: 1)]),
        bd: C.line,
        bg: C.surface,
        r: 12,
        p: pd(12, 10),
      );

  Widget _small(String text, {Color? c}) => T(text, s: 11.5, c: c ?? C.muted);

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope, d = scope.data, t = scope.totals;
    final holders = [for (final h in maps(d['holders'])) if (h['name'] != nobody || numOf(h['balance']) != 0) h];
    final shops = maps(d['shops']), payables = maps(d['payables']), checks = maps(d['cashChecks']);
    final cash = numOf(t['cash']), net = numOf(t['net'] ?? t['cash']), shopDue = numOf(t['shopDue']), payable = numOf(t['payable']);
    final mine = scope.myName;
    bool canSee(Object? name) => scope.manager || (scope.member && name == mine);
    final sorted = [...shops.where((s) => numOf(s['due']) > 0), ...shops.where((s) => numOf(s['due']) <= 0)];

    return Stack(
      children: [
        vs([
          grid([
            _stat('তহবিলে নগদ', signedTaka(cash)),
            _stat('দোকানে বাকি', taka(shopDue), shopDue > 0 ? _orange : null),
            _stat('মোট দেনা (কে কত পাবে)', taka(payable), payable > 0 ? _red : null),
            _stat('সব দেনা মিটিয়ে থাকবে', signedTaka(net), net < 0 ? _red : _green),
          ]),
          CardBox(
            title: 'কার হাতে কত টাকা',
            action: scope.manager ? fx(T('নামে চাপ দিয়ে বিবরণী বা ক্যাশ মেলান', s: 12, c: C.muted, align: TextAlign.right)) : null,
            child: vs([
              if (holders.isEmpty) const Empty('এখনো কারো হাতে টাকা নেই।') else divided([for (final h in holders) _holder(h, canSee(h['name']), mine)]),
              if (scope.member && !scope.manager && mine.isNotEmpty && !holders.any((h) => h['name'] == mine))
                Padding(
                  padding: po(t: 12),
                  child: Tap(onTap: () => setState(() => _statementOf = mine), child: T('আমার বিবরণী দেখুন →', s: 14, w: 600, c: C.brand)),
                ),
            ]),
          ),
          CardBox(
            title: 'দোকানের বাকি',
            action: shopDue > 0 ? T(taka(shopDue), s: 14, w: 700, c: _orange) : null,
            child: shops.isEmpty
                ? const Empty('কোনো দোকানে বাকি নেই। দোকান থেকে টাকা না দিয়ে জিনিস আনলে “লেনদেন লিখুন” থেকে “বাকিতে কেনা” বাছুন।')
                : vs([for (final s in sorted) _shop(s)], gap: 10),
          ),
          CardBox(
            title: 'কে কত পাবে',
            action: payables.isEmpty ? null : T(taka(payable), s: 14, w: 700, c: _red),
            child: payables.isEmpty ? const Empty('তহবিলের কাছে কারো কোনো পাওনা নেই। ✓') : divided([for (final p in payables) _payable(p)]),
          ),
          if (scope.member)
            CardBox(
              title: 'ক্যাশ মেলানোর ইতিহাস',
              child: checks.isEmpty
                  ? Empty(scope.manager ? 'এখনো কারো ক্যাশ গুনে মেলানো হয়নি। উপরে নামের পাশে “ক্যাশ মেলান” চাপুন।' : 'এখনো কারো ক্যাশ মেলানো হয়নি।')
                  : divided([for (final c in checks) _check(c)]),
            ),
        ], gap: 16),
        if (_statementOf.isNotEmpty) _StatementSheet(id: scope.id, name: _statementOf, onClose: () => setState(() => _statementOf = '')),
        if (_checkOf != null)
          _CashCheckSheet(
            id: scope.id,
            holder: _checkOf!,
            onClose: () => setState(() => _checkOf = null),
            onDone: () {
              setState(() => _checkOf = null);
              scope.reload();
            },
          ),
      ],
    );
  }

  Widget _holder(J h, bool see, String mine) {
    final name = str(h['name']), balance = numOf(h['balance']);
    return Padding(
      padding: pd(0, 10),
      child: vs([
        hs([
          avatar(name),
          ex(vs([
            TR([sp(name), if (name == mine) sp('  (আপনি)', s: 12, w: 400, c: C.muted)], w: 600, max: 1),
            T(
              joinParts([
                'জমা নিয়েছেন ${taka(h['received'])}',
                if (truthy(h['taken'])) 'পেয়েছেন ${taka(h['taken'])}',
                'খরচ ${taka(h['spent'])}',
                if (truthy(h['given'])) 'দিয়েছেন ${taka(h['given'])}',
              ]),
              s: 11.5,
              c: C.muted,
              max: 1,
            ),
          ])),
          vs([
            T(signedTaka(balance), w: 700, c: balance < 0 ? _red : null),
            T(balance < 0 ? 'তহবিল তাঁকে দেবে' : 'হাতে আছে', s: 10.5, w: 500, c: C.muted),
          ], x: CrossAxisAlignment.end),
        ], gap: 12),
        if (see || widget.scope.manager)
          Padding(
            padding: po(l: 48, t: 8),
            child: hs([
              if (see) Btn.soft('বিবরণী', icon: 'doc', iconSize: 14, s: 12, r: 8, p: pd(12, 6), onTap: () => setState(() => _statementOf = name)),
              if (widget.scope.manager) Btn.soft('ক্যাশ মেলান', icon: 'scale', iconSize: 14, s: 12, r: 8, p: pd(12, 6), onTap: () => setState(() => _checkOf = h)),
            ], gap: 8),
          ),
      ]),
    );
  }

  Widget _shop(J s) {
    final due = numOf(s['due']), credit = numOf(s['credit']);
    final by = s['by'] is List ? (s['by'] as List).join(', ') : '';
    return Opacity(
      opacity: due > 0 ? 1 : .7,
      child: box(
        vs([
          hs([
            Ic('store', c: C.muted),
            ex(T(str(s['name']), w: 700, max: 1)),
            due > 0 ? T('বাকি ${taka(due)}', w: 700, c: _orange) : T('✓ সব শোধ', s: 12, w: 600, c: _green),
          ], gap: 8),
          gapH(6),
          Bar(credit > 0 ? numOf(s['paid']) : 1, credit > 0 ? credit : 1, h: 6, c: tw('emerald', 500), track: C.lineA(.6)),
          gapH(6),
          _small('বাকিতে আনা ${taka(credit)} (${bn(s['count'])} বার) · শোধ ${taka(s['paid'])}${truthy(s['last']) ? ' · শেষ ${dateBn(s['last'])}' : ''}${by.isEmpty ? '' : '\nএনেছেন: $by'}'),
          if (due > 0 && widget.scope.member && widget.scope.event['status'] != 'closed')
            Padding(
              padding: po(t: 8),
              child: Tap(
                onTap: () => widget.scope.openEntry(preset: {'kind': 'settle', 'party': s['name']}),
                child: T('শোধ লিখুন →', s: 12, w: 600, c: C.brand),
              ),
            ),
        ]),
        bd: C.line,
        r: 12,
        p: pa(12),
      ),
    );
  }

  Widget _payable(J p) {
    final shop = p['type'] == 'shop', hue = shop ? 'orange' : 'rose';
    return Padding(
      padding: pd(0, 10),
      child: hs([
        iconBox(shop ? 'store' : 'user', size: 32, icon_: 16, r: 8, bg: tint(hue), c: tone(hue, 700, 300)),
        ex(vs([
          T(str(p['name']), w: 600, max: 1),
          T(shop ? 'দোকানের বাকি${truthy(p['last']) ? ' · শেষ ${dateBn(p['last'])}' : ''}' : p['type'] == 'person' ? 'নিজের পকেট থেকে বেশি খরচ করেছেন' : 'অগ্রিমের চেয়ে বেশি খরচ করেছেন', s: 11.5, c: C.muted, max: 1),
        ])),
        T(taka(p['amount']), w: 700),
      ], gap: 12),
    );
  }

  Widget _check(J c) {
    final diff = numOf(c['diff']), ok = diff == 0, hue = ok ? 'emerald' : 'rose';
    final by = str(mapOf(c['by'])['name']);
    return Padding(
      padding: pd(0, 10),
      child: hs([
        box(Center(child: ok ? Ic('check', size: 15, c: tone(hue, 700, 300)) : T('!', s: 14, c: tone(hue, 700, 300))), w: 32, h: 32, r: 99, bg: tint(hue, 100, .15)),
        ex(vs([
          T(str(c['holder']), s: 14, w: 600, max: 1),
          T(joinParts(['${dateBn(c['at'], Df.dmy)} ${dateBn(c['at'], Df.hm)}', 'মিলিয়েছেন ${by.isEmpty ? '—' : by}', c['note']]), s: 11.5, c: C.muted, max: 1),
        ])),
        vs([
          T('হিসাবে ${taka(c['expected'])} · গুনে ${taka(c['counted'])}', s: 12, c: C.muted),
          T(ok ? 'মিলেছে' : '${diff > 0 ? 'বেশি' : 'কম'} ${taka(diff.abs())}', s: 14, w: 700, c: ok ? _green : _red),
        ], x: CrossAxisAlignment.end),
      ], gap: 12),
    );
  }
}

/* ---------- ক্যাশ গুনে মেলানো ---------- */
class _CashCheckSheet extends StatefulWidget {
  const _CashCheckSheet({required this.id, required this.holder, required this.onClose, required this.onDone});

  final String id;
  final J holder;
  final VoidCallback onClose, onDone;

  @override
  State<_CashCheckSheet> createState() => _CashCheckSheetState();
}

class _CashCheckSheetState extends State<_CashCheckSheet> {
  String _counted = '', _note = '';
  bool _busy = false;

  Future<void> _save() async {
    if (_counted.trim().isEmpty) return notifyError('গুনে কত টাকা পাওয়া গেল, লিখুন');
    final name = str(widget.holder['name']);
    setState(() => _busy = true);
    try {
      final c = await FundApi.cashCheck(widget.id, {'holder': name, 'counted': numOf(_counted), 'note': _note.trim()});
      final diff = numOf(c['diff']);
      notifySuccess(diff == 0 ? '$name: হিসাব মিলেছে ✓' : '$name: পার্থক্য ${taka(diff.abs())} লেখা হলো');
      widget.onDone();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = str(widget.holder['name']), balance = numOf(widget.holder['balance']);
    final has = _counted.trim().isNotEmpty;
    final diff = has ? ((numOf(_counted) - balance) * 100).round() / 100 : 0;
    return Sheet(
      onClose: widget.onClose,
      title: 'ক্যাশ মেলান · $name',
      footer: Btn(_busy ? 'লেখা হচ্ছে…' : 'মেলানোর ফল লিখে রাখুন', busy: _busy, onTap: _save, full: true, p: pd(24, 12)),
      child: vs([
        box(
          vs([
            T('হিসাব অনুযায়ী $name-এর হাতে থাকার কথা', s: 12, c: C.muted, align: TextAlign.center),
            T(signedTaka(balance), s: 30, w: 700, c: balance < 0 ? tw('rose', 600) : null, align: TextAlign.center),
          ]),
          bg: C.lineA(.35),
          r: 12,
          p: pa(16),
        ),
        gapH(16),
        TR([sp('গুনে কত টাকা পাওয়া গেল '), sp('*', c: tw('rose', 600))], s: 14, lh: 28.9, w: 600, c: C.ink.withValues(alpha: .85)),
        Input(value: _counted, autofocus: true, number: true, allow: moneyChars, hint: 'টাকার অঙ্ক লিখুন', style: ts(18, w: 600), onChanged: (v) => setState(() => _counted = v)),
        if (has)
          Padding(
            padding: po(t: 8),
            child: box(
              T(diff == 0 ? '✓ হিসাব পুরোপুরি মিলেছে' : 'হিসাবের চেয়ে ${taka(diff.abs())} ${diff > 0 ? 'বেশি' : 'কম'} পাওয়া গেছে', s: 14, w: 600, c: tone(diff == 0 ? 'emerald' : 'rose', 800, 300)),
              bg: tint(diff == 0 ? 'emerald' : 'rose'),
              r: 8,
              p: pd(12, 8),
            ),
          ),
        gapH(12),
        field('নোট', Input(value: _note, onChanged: (v) => setState(() => _note = v), hint: diff != 0 ? 'যেমন: একটি খরচ লেখা বাকি ছিল' : 'যেমন: সন্ধ্যায় গুনে দেখা'), opt: '(ঐচ্ছিক)'),
        gapH(12),
        T('এটি শুধু মেলানোর রেকর্ড; তহবিলের হিসাব নিজে থেকে বদলায় না। পার্থক্য থাকলে কারণ খুঁজে বাদ পড়া লেনদেনটি লিখুন।', s: 12, lh: 19.5, c: C.muted),
      ]),
    );
  }
}

/* ---------- একজনের হাতের টাকার বিবরণী ---------- */
const _kindWord = {'opening': 'শুরুর জমা', 'income': 'আয়', 'refund': 'অগ্রিম ফেরত', 'expense': 'খরচ', 'advance': 'অগ্রিম', 'out': 'অন্যত্র', 'handover': 'হস্তান্তর', 'credit': 'বাকিতে', 'settle': 'বাকি শোধ', 'return': 'জিনিস ফেরত'};

class _StatementSheet extends StatefulWidget {
  const _StatementSheet({required this.id, required this.name, required this.onClose});

  final String id, name;
  final VoidCallback onClose;

  @override
  State<_StatementSheet> createState() => _StatementSheetState();
}

class _StatementSheetState extends State<_StatementSheet> {
  final _paper = GlobalKey();
  J? _st;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = '');
    try {
      final st = await FundApi.statement(widget.id, widget.name);
      if (mounted) setState(() => _st = st);
    } catch (e) {
      if (mounted) setState(() => _err = errText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = _st;
    return Sheet(
      wide: true,
      onClose: widget.onClose,
      title: 'হিসাব বিবরণী · ${widget.name}',
      footer: ExportBar(node: _paper, enabled: st != null, fileBase: 'হিসাব-বিবরণী-${widget.name}-${str(mapOf(st?['event'])['title'])}', title: '${widget.name}-এর হিসাব বিবরণী'),
      child: _err.isNotEmpty
          ? Padding(
              padding: pd(0, 40),
              child: vs([T(_err, s: 14, c: tw('rose', 600), align: TextAlign.center), gapH(12), Btn.soft('আবার চেষ্টা', onTap: _load)], x: CrossAxisAlignment.center),
            )
          : st == null
              ? const Skel(h: 384, a: .4)
              : paperFrame(Paper(node: _paper, children: statementPaper(st))),
    );
  }
}

List<Widget> statementPaper(J st) {
  final s = mapOf(st['summary']), e = mapOf(st['event']);
  double n(String k) => numOf(s[k]);
  final balance = n('balance');
  final inAll = n('received') + n('taken'), outAll = n('spent') + n('given');
  TextSpan res(num diff) => b(diff == 0 ? 'মিলেছে' : '${diff > 0 ? 'বেশি' : 'কম'} ${tk(diff.abs())}', c: diff == 0 ? Pc.good : Pc.bad);
  return [
    PaperHead(kind: 'হিসাব বিবরণী', title: str(st['holder']), sub: joinParts([e['title'], e['place'], eventSpan(e)]), right: '${bn(s['count'])}টি লাইন'),
    gapH(18),
    paperTiles([
      ('জমা নিয়েছেন', tk(inAll), 'good', n('taken') != 0 ? 'অন্যের কাছ থেকে পেয়েছেন ${tk(n('taken'))}' : ''),
      ('খরচ ও দিয়েছেন', tk(outAll), 'bad', n('given') != 0 ? 'অন্যকে দিয়েছেন ${tk(n('given'))}' : ''),
      (balance < 0 ? 'তহবিল তাঁকে দেবে' : 'এখন হাতে থাকার কথা', tk(balance.abs()), balance < 0 ? 'bad' : 'brand', n('credit') != 0 ? 'দোকানে বাকিতে এনেছেন ${tk(n('credit'))}' : ''),
    ]),
    paperSection('লেনদেনের বিবরণ', note: 'তারিখ অনুযায়ী; প্রতিটি লাইনের পর হাতে কত', children: [
      if (maps(st['rows']).isEmpty)
        pt('কোনো লেনদেন নেই।', c: Pc.muted)
      else
        PTable(
          cols: const [Col('#', w: 34), Col('তারিখ', w: 92), Col('বিবরণ'), Col('জমা', w: 84, right: true), Col('খরচ/দেওয়া', w: 92, right: true), Col('হাতে', w: 92, right: true)],
          rows: [
            for (final (i, r) in maps(st['rows']).indexed)
              [
                bn(i + 1),
                dateBn(r['date'], Df.dmy2),
                TextSpan(children: [
                  sp(str(r['title']), w: 600),
                  sp(
                    ' · ${_kindWord[r['kind']] ?? r['kind']}'
                    '${truthy(r['info']) ? ' (${r['kind'] == 'credit' ? '${tk(r['amount'])}, হাতের টাকা নয়' : '${r['info']}, ${tk(r['amount'])}'})' : ''}'
                    '${truthy(r['note']) ? ' · ${r['note']}' : ''}',
                    s: 11.5,
                    c: Pc.muted,
                  ),
                ]),
                truthy(r['in']) ? sp(tk(r['in']), c: Pc.good) : '',
                truthy(r['out']) ? sp(tk(r['out']), c: Pc.bad) : '',
                b(tk(r['balance']), c: numOf(r['balance']) < 0 ? Pc.bad : null),
              ],
          ],
          foot: ['', '', 'মোট', tk(inAll), tk(outAll), tk(balance)],
        ),
    ]),
    if (maps(st['checks']).isNotEmpty)
      paperSection('ক্যাশ গুনে মেলানো', children: [
        PTable(
          cols: const [Col('কবে', w: 170), Col('হিসাবে', right: true), Col('গুনে', right: true), Col('ফল', right: true), Col('মিলিয়েছেন')],
          rows: [for (final c in maps(st['checks'])) [dateBn(c['at'], Df.dmyt), tk(c['expected']), tk(c['counted']), res(numOf(c['diff'])), str(mapOf(c['by'])['name'])]],
        ),
      ]),
    signatures(['${st['holder']} (স্বাক্ষর)', 'ম্যানেজার (স্বাক্ষর)']),
    paperFoot('${e['title']} · তহবিলের অনুমোদিত হিসাব থেকে তৈরি'),
  ];
}

/// অনুষ্ঠানের দিন: "৫ জানুয়ারি, ২০২৭ – ৮ জানুয়ারি, ২০২৭"
String eventSpan(J e) => joinParts([
      if (truthy(e['startDate'])) dateBn(e['startDate'], Df.dMLy),
      if (truthy(e['endDate']) && e['endDate'] != e['startDate']) dateBn(e['endDate'], Df.dMLy),
    ], ' – ');
