import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/features/fund/cash_tab.dart' show eventSpan;
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/plan_common.dart' show peopleOf;

/*
 * সমাপনী হিসাব প্রতিবেদন: অনুষ্ঠান শেষে সবার সামনে দেওয়ার মতো পূর্ণ রিপোর্ট, তহবিলের লাইভ হিসাব থেকে।
 * চাইলে সব লেনদেন ও আয়োজনের তালিকাও যুক্ত হয়। ছবি, PDF (A4, কয়েক পাতা), প্রিন্ট, শেয়ার।
 */
class ReportTab extends StatefulWidget {
  const ReportTab({super.key, required this.scope});

  final FundScope scope;

  @override
  State<ReportTab> createState() => _ReportTabState();
}

class _ReportTabState extends State<ReportTab> {
  static const _store = FlutterSecureStorage();

  final _paper = GlobalKey();
  bool _withList = false, _withPlan = true, _loading = false;
  List<J>? _list;
  J? _plan;
  String _note = '';

  String get _noteKey => 'fund-report-note:${widget.scope.id}';

  @override
  void initState() {
    super.initState();
    // ম্যানেজারের নিজের লেখা বক্তব্য: এই ফোনে খসড়া হিসেবে থাকে, রিপোর্টে ছাপা হয়
    _store.read(key: _noteKey).then((v) {
      if (mounted && v != null) setState(() => _note = v);
    }).catchError((_) {});
    FundApi.plan(widget.scope.id).then((p) {
      if (mounted) setState(() => _plan = p);
    }).catchError((_) {});
  }

  Future<void> _toggleList(bool on) async {
    if (!on) return setState(() => _withList = false);
    if (_list == null) {
      setState(() => _loading = true);
      try {
        final all = <J>[];
        for (var page = 1; page <= 10; page++) {
          final r = await FundApi.entries(widget.scope.id, {'status': 'approved', 'limit': 500, 'page': page});
          all.addAll(maps(r['items']));
          if (page >= numOf(r['pages'])) break;
        }
        all.sort((a, b) => '${a['date']}${a['_id']}'.compareTo('${b['date']}${b['_id']}'));
        _list = all;
      } catch (e) {
        notifyError(e);
        return;
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
    if (mounted) setState(() => _withList = true);
  }

  @override
  Widget build(BuildContext context) {
    final title = str(widget.scope.event['title']);
    return vs([
      box(
        vs([
          hs([
            iconBox('doc', size: 40, icon_: 20, bg: C.brandA(.12), c: C.brand),
            ex(vs([
              const T('সমাপনী হিসাব প্রতিবেদন', w: 700),
              T('অনুষ্ঠান শেষে সবার সামনে দেওয়ার মতো পূর্ণ হিসাব: আয়, খাতওয়ারি খরচ, প্রণামী, কার হাতে কত, দোকানের বাকি ও স্বাক্ষরের জায়গা।', s: 14, c: C.muted),
            ])),
          ], gap: 12, x: top),
          gapH(12),
          Check(value: _withList, onChange: _loading ? null : _toggleList, label: _loading ? 'লেনদেন আনা হচ্ছে…' : 'শেষে সব লেনদেনের তালিকা যুক্ত করুন'),
          gapH(8),
          Check(value: _withPlan, onChange: (v) => setState(() => _withPlan = v), label: 'আয়োজনের হিসাব যুক্ত করুন (কর্মসূচি, দায়িত্ব, প্রস্তুতি, সেবা, দান, ধার, কে কী করেছেন)'),
          gapH(12),
          field(
            'ম্যানেজারের বক্তব্য (রিপোর্টে ছাপা হবে)',
            Input(
              value: _note,
              lines: 4,
              maxLength: 3000,
              style: ts(15, lh: 24.4),
              p: pd(16, 8),
              hint: 'যেমন: পূজা কেমন হলো, কী ভালো হয়েছে, কোথায় সমস্যা হয়েছে, কারা বিশেষ সহযোগিতা করেছেন, আগামী বছরের জন্য পরামর্শ…',
              onChanged: (v) {
                setState(() => _note = v);
                _store.write(key: _noteKey, value: v).catchError((_) {});
              },
            ),
          ),
          gapH(4),
          T('লেখাটি এই ডিভাইসে খসড়া হিসেবে থেকে যায়। প্রতিটি নতুন লাইন রিপোর্টে আলাদা অনুচ্ছেদ হবে।', s: 12, c: C.muted),
          gapH(12),
          ExportBar(node: _paper, fileBase: 'সমাপনী-রিপোর্ট-$title', title: '$title · সমাপনী হিসাব প্রতিবেদন'),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 12,
        p: pa(16),
      ),
      paperFrame(Paper(node: _paper, children: reportPaper(widget.scope.data, list: _withList ? _list : null, plan: _withPlan ? _plan : null, note: _note))),
    ], gap: 12);
  }
}

const _kindWord = {'income': 'আয়', 'expense': 'খরচ', 'advance': 'অগ্রিম', 'refund': 'অগ্রিম ফেরত', 'out': 'অন্যত্র পাঠানো', 'handover': 'হস্তান্তর', 'credit': 'বাকিতে কেনা', 'settle': 'বাকি শোধ', 'return': 'জিনিস ফেরত'};
const _catColors = [Color(0xFF257DE0), Color(0xFFF47230), Color(0xFF00B894), Color(0xFFF2A600), Color(0xFFEE7FAC), Color(0xFF008A17), Color(0xFF6A4CE2)];
const _rest = Color(0xFFA3A3B0);

String _pc(Object? a, Object? b) => '${bn(pct(numOf(a), numOf(b)).round())}%';
Widget _muted(String t) => Padding(padding: po(t: 6), child: pt(t, s: 12.5, c: Pc.muted));
TextSpan _good(bool ok, String t) => b(t, c: ok ? Pc.good : Pc.bad);

List<Widget> reportPaper(J data, {List<J>? list, J? plan, String note = ''}) {
  List<J> rows(String k) => maps(data[k]);
  final ev = mapOf(data['event']), t = mapOf(data['totals']);
  double n(String k) => numOf(t[k]);
  final sources = rows('bySource'), incomeBy = rows('incomeBy'), cats = rows('byCategory'), pledges = rows('pledges'), shops = rows('shops'), payables = rows('payables');
  final budgeted = [for (final i in rows('items')) if (numOf(i['budget']) > 0 || numOf(i['spent']) > 0) i];
  final full = pledges.where((p) => numOf(p['amount']) > 0 && numOf(p['paid']) >= numOf(p['amount'])).length;
  final owing = [for (final p in pledges) if (numOf(p['due']) > 0) p]..sort((a, b) => numOf(b['due']).compareTo(numOf(a['due'])));
  final net = numOf(t['net'] ?? t['cash']);
  final holders = [for (final h in rows('holders')) if (numOf(h['balance']) != 0 || truthy(h['received']) || truthy(h['spent'])) h];
  final team = [for (final p in maps(ev['managers'])) (str(p['name']), 'ম্যানেজার'), for (final p in maps(ev['assistants'])) (str(p['name']), 'সহকারী')];
  final campaign = mapOf(ev['campaign']);
  final others = [for (final p in payables) if (p['type'] != 'shop') p];
  final paras = [for (final x in note.trim().split(RegExp(r'\n+'))) if (x.trim().isNotEmpty) x];
  final shopDue = n('shopDue');

  final points = [
    '${ev['title']} আয়োজনে মোট আয় ${tk(n('income'))}${n('opening') != 0 ? ' (শুরুর জমা ${tk(n('opening'))} আলাদা)' : ''}, মোট ব্যয় ${tk(n('expense'))}।',
    if (cats.isNotEmpty) 'সবচেয়ে বেশি খরচ হয়েছে “${cats.first['label']}” খাতে: ${tk(cats.first['amount'])}, যা মোট ব্যয়ের ${_pc(cats.first['amount'], n('expense'))}।',
    if (n('pledged') > 0) 'প্রণামী/চাঁদা ধার্য ${tk(n('pledged'))}, আদায় ${tk(n('pledgePaid'))} (${_pc(n('pledgePaid'), n('pledged'))}); ${bn(full)} জন পুরো দিয়েছেন, বাকি ${tk(n('pledgeDue'))}।',
    if (n('budget') > 0) 'ফর্দের বাজেট ${tk(n('budget'))}; খরচ বাজেটের ${bn((n('expense') / n('budget') * 100).round())}%।',
    shopDue > 0 ? 'দোকানে এখনো বাকি ${tk(shopDue)}; সব দেনা মিটিয়ে তহবিলে থাকবে ${tk(net)}।' : 'কোনো দোকানে বাকি নেই; তহবিলে এখন ${tk(n('cash'))}।',
  ];

  return [
    PaperHead(
      kind: 'সমাপনী হিসাব প্রতিবেদন',
      title: str(ev['title']),
      sub: joinParts([ev['place'], eventSpan(ev), if (campaign.isNotEmpty) 'প্রণামী: ${campaign['title']}']),
      right: 'অবস্থা: ${eventStatus[ev['status']] ?? ev['status']}',
    ),
    gapH(18),
    paperTiles([
      ('মোট আয়', tk(n('income')), 'good', n('opening') != 0 ? 'শুরুর জমা ${tk(n('opening'))}' : ''),
      ('মোট ব্যয়', tk(n('expense')), 'bad', n('credit') != 0 ? 'এর মধ্যে বাকিতে ${tk(n('credit'))}' : ''),
      ('তহবিলে নগদ', tk(n('cash')), 'brand', n('advanceOpen') != 0 ? 'অগ্রিম হিসেবে বাইরে ${tk(n('advanceOpen'))}' : ''),
    ]),
    gapH(10),
    paperTiles([
      ('দোকানে বাকি', tk(shopDue), shopDue > 0 ? 'bad' : '', ''),
      ('মোট দেনা (কে কত পাবে)', tk(n('payable')), n('payable') > 0 ? 'bad' : '', ''),
      ('সব দেনা মিটিয়ে থাকবে', tk(net), net < 0 ? 'bad' : 'good', ''),
    ]),
    paperSection('এক নজরে', children: [
      for (final p in points)
        Padding(
          padding: po(b: 3),
          child: hs([Padding(padding: po(l: 6, t: 8), child: box(null, w: 4, h: 4, r: 4, bg: Pc.ink)), ex(pt(p, s: 13.5))], gap: 8, x: top),
        ),
    ]),
    if (paras.isNotEmpty)
      paperSection('ম্যানেজারের বক্তব্য', children: [
        Container(
          padding: pd(14, 10),
          decoration: const BoxDecoration(color: Color(0xFFF7F6FE), border: Border(left: BorderSide(color: Pc.brand, width: 3))),
          child: vs([
            for (final p in paras) pt(p, s: 13.5, k: 1.65),
            pt('— ${team.isEmpty || team.first.$2 != 'ম্যানেজার' ? 'ম্যানেজার' : team.first.$1}', s: 12, c: Pc.muted, align: TextAlign.right),
          ], gap: 6),
        ),
      ]),
    paperSection('আয়ের উৎস', note: 'মোট ${tk(n('income'))}', children: [
      if (sources.isEmpty)
        _muted('কোনো আয় নেই।')
      else
        PTable(
          cols: const [Col('উৎস'), Col('', w: 200), Col('টাকা', right: true, w: 110), Col('ভাগ', right: true, w: 60)],
          rows: [
            for (final s in sources)
              [truthy(s['label']) ? s['label'] as Object : fundSources[s['key']] ?? str(s['key']), miniBar(numOf(s['amount']), numOf(sources.first['amount']), Pc.good), tk(s['amount']), _pc(s['amount'], n('income'))],
          ],
          foot: ['মোট', '', tk(n('income')), '১০০%'],
        ),
    ]),
    if (incomeBy.isNotEmpty)
      paperSection('কে কত দিলেন', note: 'উৎস ধরে, বেশি থেকে কম', children: [
        for (final g in incomeBy) ...[
          gapH(10),
          TR([sp(str(g['label']), w: 700), sp(' · ${bn(maps(g['people']).length)} জন · ${tk(g['amount'])}', c: Pc.muted)], s: 13, lh: 19.5, c: Pc.brand),
          gapH(4),
          PTable(
            cols: const [Col('#', w: 36), Col('নাম'), Col('বিস্তারিত'), Col('বার', right: true, w: 48), Col('টাকা', right: true, w: 100)],
            rows: [for (final (i, p) in maps(g['people']).indexed) [bn(i + 1), str(p['name']), str(p['note']), bn(p['count']), tk(p['amount'])]],
            foot: ['', 'মোট', '', bn(g['count']), tk(g['amount'])],
          ),
        ],
      ]),
    paperSection('কোন খাতে কত খরচ', note: 'বেশি থেকে কম', children: [
      if (cats.isEmpty)
        _muted('কোনো খরচ নেই।')
      else ...[
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 14,
            child: hs([
              for (final (i, c) in cats.take(7).indexed) ex(ColoredBox(color: _catColors[i], child: const SizedBox.expand()), (numOf(c['amount']) * 10).round().clamp(1, 1 << 30)),
              if (cats.length > 7) ex(const ColoredBox(color: _rest, child: SizedBox.expand()), (cats.skip(7).fold(0.0, (a, c) => a + numOf(c['amount'])) * 10).round().clamp(1, 1 << 30)),
            ], gap: 2),
          ),
        ),
        gapH(10),
        PTable(
          cols: const [Col('#', w: 36), Col('খাত'), Col('', w: 190), Col('টাকা', right: true, w: 110), Col('ভাগ', right: true, w: 60)],
          rows: [
            for (final (i, c) in cats.indexed)
              () {
                final color = i < 7 ? _catColors[i] : _rest;
                return <Object>[
                  bn(i + 1),
                  hs([Padding(padding: po(t: 5), child: box(null, w: 9, h: 9, r: 9, bg: color)), ex(pt(str(c['label'])))], gap: 6, x: top),
                  miniBar(numOf(c['amount']), numOf(cats.first['amount']), color),
                  tk(c['amount']),
                  _pc(c['amount'], n('expense')),
                ];
              }(),
          ],
          foot: ['', 'মোট ব্যয়', '', tk(n('expense')), '১০০%'],
        ),
      ],
    ]),
    if (budgeted.isNotEmpty && n('budget') > 0)
      paperSection('বাজেট বনাম খরচ (ফর্দ)', note: 'বাজেট ${tk(n('budget'))}', children: [
        PTable(
          cols: const [Col('খাত'), Col('বাজেট', right: true, w: 100), Col('খরচ', right: true, w: 100), Col('বাকি/বেশি', right: true, w: 120)],
          rows: [
            for (final i in budgeted)
              [
                str(i['name']),
                truthy(i['budget']) ? tk(i['budget']) : '—',
                tk(i['spent']),
                if (!truthy(i['budget'])) '—' else sp(numOf(i['left']) < 0 ? 'বেশি ${tk(-numOf(i['left']))}' : tk(i['left']), c: numOf(i['left']) < 0 ? Pc.bad : Pc.good),
              ],
          ],
          foot: ['মোট', tk(n('budget')), tk(n('expense') - n('unbudgeted')), ''],
        ),
        if (n('unbudgeted') > 0) _muted('ফর্দের বাইরে খরচ: ${tk(n('unbudgeted'))}'),
      ]),
    if (pledges.isNotEmpty)
      paperSection('প্রণামী ও চাঁদা আদায়', note: '${bn(pledges.length)} জন · ${bn(full)} জন পুরো দিয়েছেন', children: [
        paperTiles([
          ('মোট ধার্য', tk(n('pledged')), '', ''),
          ('আদায় হয়েছে', tk(n('pledgePaid')), 'good', _pc(n('pledgePaid'), n('pledged'))),
          ('বাকি আছে', tk(n('pledgeDue')), n('pledgeDue') > 0 ? 'bad' : 'good', '${bn(owing.length)} জনের কাছে'),
        ]),
        if (owing.isNotEmpty) ...[
          gapH(10),
          PTable(
            cols: const [Col('যাঁদের কাছে বাকি'), Col('ধার্য', right: true, w: 100), Col('দিয়েছেন', right: true, w: 100), Col('বাকি', right: true, w: 100)],
            rows: [for (final p in owing) [str(p['name']), tk(p['amount']), tk(p['paid']), b(tk(p['due']), c: Pc.bad)]],
          ),
        ],
      ]),
    if (holders.isNotEmpty)
      paperSection('কার হাতে কত টাকা', note: 'জমা নেওয়া, খরচ, হস্তান্তর মিলিয়ে', children: [
        PTable(
          cols: const [Col('নাম'), Col('জমা নিয়েছেন', right: true), Col('খরচ', right: true), Col('দিয়েছেন/পেয়েছেন', right: true, flex: 1.5), Col('এখন', right: true, w: 110)],
          rows: [
            for (final h in holders)
              [str(h['name']), tk(h['received']), tk(h['spent']), truthy(h['given']) || truthy(h['taken']) ? '${tk(h['given'])} / ${tk(h['taken'])}' : '—', b(tk(h['balance']), c: numOf(h['balance']) < 0 ? Pc.bad : null)],
          ],
          foot: ['মোট', '', '', '', tk(n('cash'))],
        ),
      ]),
    if (shops.isNotEmpty || payables.isNotEmpty)
      paperSection('দোকানের বাকি ও পাওনা', children: [
        if (shops.isNotEmpty)
          PTable(
            cols: const [Col('দোকান'), Col('বাকিতে আনা', right: true), Col('শোধ', right: true), Col('বাকি', right: true, w: 100), Col('এনেছেন')],
            rows: [for (final s in shops) [str(s['name']), tk(s['credit']), tk(s['paid']), _good(numOf(s['due']) <= 0, numOf(s['due']) > 0 ? tk(s['due']) : 'শোধ'), s['by'] is List ? (s['by'] as List).join(', ') : '']],
            foot: ['মোট', tk(n('credit')), tk(n('settled')), tk(shopDue), ''],
          ),
        if (others.isNotEmpty) ...[
          gapH(10),
          PTable(
            cols: const [Col('আর যাঁরা তহবিল থেকে পাবেন'), Col('কেন'), Col('টাকা', right: true, w: 100)],
            rows: [for (final p in others) [str(p['name']), p['type'] == 'person' ? 'নিজের পকেট থেকে বেশি খরচ' : 'অগ্রিমের চেয়ে বেশি খরচ', tk(p['amount'])]],
          ),
        ],
      ]),
    if (rows('advances').isNotEmpty)
      paperSection('অগ্রিমের হিসাব', children: [
        PTable(
          cols: const [Col('কাকে'), Col('অগ্রিম', right: true), Col('খরচ', right: true), Col('ফেরত', right: true), Col('অবস্থা', right: true, flex: 1.5)],
          rows: [
            for (final a in rows('advances'))
              [str(a['party']), tk(a['amount']), tk(a['spent']), tk(a['refund']), numOf(a['left']) == 0 ? 'মিটেছে' : numOf(a['left']) > 0 ? 'হাতে ${tk(a['left'])}' : 'তহবিল দেবে ${tk(-numOf(a['left']))}'],
          ],
        ),
      ]),
    if (rows('cashChecks').isNotEmpty)
      paperSection('ক্যাশ গুনে মেলানো', note: 'সর্বশেষগুলো', children: [
        PTable(
          cols: const [Col('কার'), Col('কবে'), Col('হিসাবে', right: true), Col('গুনে', right: true), Col('ফল', right: true)],
          rows: [
            for (final c in rows('cashChecks').take(12))
              [str(c['holder']), dateBn(c['at'], Df.dmt), tk(c['expected']), tk(c['counted']), _good(numOf(c['diff']) == 0, numOf(c['diff']) == 0 ? 'মিলেছে' : '${numOf(c['diff']) > 0 ? 'বেশি' : 'কম'} ${tk(numOf(c['diff']).abs())}')],
          ],
        ),
      ]),
    if (team.isNotEmpty || maps(ev['committee']).isNotEmpty)
      paperSection('দায়িত্বে ছিলেন', children: [
        grid([
          for (final (name, post) in [for (final m in maps(ev['committee'])) (str(m['name']), truthy(m['post']) ? str(m['post']) : 'কমিটি'), ...team])
            box(vs([pt(name, s: 13.5, w: 600), pt(post, s: 11.5, c: Pc.muted)]), bd: Pc.rule, r: 10, p: pd(10, 6)),
        ], cols: 3),
      ]),
    if (list != null)
      paperSection('সব অনুমোদিত লেনদেন', note: '${bn(list.length)}টি', children: [
        PTable(
          cols: const [Col('#', w: 42), Col('তারিখ', w: 90), Col('ধরন', w: 86), Col('বিবরণ'), Col('কার হাতে', w: 110), Col('টাকা', right: true, w: 96)],
          rows: [
            for (final (i, e) in list.indexed)
              () {
                final kind = e['kind'], plus = const {'income', 'refund', 'return'}.contains(kind), moved = kind == 'handover';
                final info = joinParts([e['party'], e['category'], e['sourceLabel']]);
                return <Object>[
                  bn(i + 1),
                  dateBn(e['date'], Df.dmy2),
                  _kindWord[kind] ?? str(kind),
                  info.isEmpty ? '—' : info,
                  moved ? '${e['holder']} → ${e['toHolder']}' : str(e['holder']),
                  sp('${plus ? '+' : moved ? '' : '−'}${tk(numOf(e['amount']).abs())}', c: plus ? Pc.good : moved ? Pc.muted : Pc.bad),
                ];
              }(),
          ],
        ),
      ]),
    // আয়োজনের অংশ সবার শেষে (লেনদেনের তালিকার পরে, স্বাক্ষরের আগে)
    if (plan != null) ..._planReport(plan, holders, team),
    box(
      pt('এই প্রতিবেদনের প্রতিটি অঙ্ক তহবিলের অনুমোদিত লেনদেন থেকে নিজে থেকে হিসাব করা। প্রতিটি লেনদেন কে কখন লিখেছেন ও অনুমোদন দিয়েছেন, তা স্থায়ীভাবে লেখা আছে।', s: 12.5, c: Pc.brand),
      mg: po(t: 26),
      bg: const Color(0xFFF3F2FD),
      r: 10,
      p: pd(14, 10),
    ),
    signatures(['ম্যানেজার', 'কোষাধ্যক্ষ', 'সভাপতি']),
    paperFoot('${ev['title']} · সমাপনী হিসাব প্রতিবেদন'),
  ];
}

const _st = {'done': 'সম্পন্ন', 'doing': 'চলছে', 'todo': 'বাকি', 'planned': 'হয়নি/লেখা হয়নি', 'out': 'ফেরত বাকি', 'returned': 'ফেরত দেওয়া'};
const _dst = {'done': 'সম্পন্ন', 'doing': 'চলছে', 'planned': 'নির্ধারিত', 'todo': 'বাকি'};

/// আয়োজনের সমাপনী অংশ: কর্মসূচি, দান, ধারের তালিকা আর প্রত্যেকে কী দায়িত্ব/কাজ/সেবা/দান করেছেন
List<Widget> _planReport(J plan, List<J> holders, List<(String, String)> team) {
  final rows = [for (final r in maps(plan['items'])) if (!truthy(r['cancelled'])) r];
  if (rows.isEmpty) return const [];
  String order(J r) => '${truthy(r['date']) ? r['date'] : '9'}|${str(r['from'])}';
  List<J> of(String t) => [for (final r in rows) if (r['type'] == t) r]..sort((a, b) => t == 'gift' || t == 'mandap' || t == 'borrow' ? 0 : order(a).compareTo(order(b)));
  String day(J r) => truthy(r['date']) ? dateBn(r['date']) : '—';
  String hm(J r) => joinParts([bnDigits(str(r['from'])), bnDigits(str(r['to']))], '–');
  String or(String v, [String e = '—']) => v.isEmpty ? e : v;
  String qty(J r) => truthy(r['qty']) ? ' ${bn(r['qty'])} ${str(r['unit'])}'.trimRight() : '';

  final duty = of('duty'), task = of('task'), seva = of('seva'), gifts = [...of('gift'), ...of('mandap')], borrow = of('borrow'), program = of('program');
  final people = <String, Map<String, List<String>>>{};
  void add(Object? name, String kind, String text) {
    final who = str(name).trim();
    if (who.isNotEmpty) ((people[who] ??= {})[kind] ??= []).add(text);
  }

  for (final r in duty) {
    for (final p in peopleOf(r)) {
      add(p, 'duty', '${r['title']}${truthy(r['date']) ? ' (${day(r)})' : ''}');
    }
    if (truthy(r['group']) && peopleOf(r).isEmpty) add(r['group'], 'duty', str(r['title']));
  }
  for (final r in task) {
    for (final p in peopleOf(r)) {
      add(p, 'task', '${r['title']} — ${_st[r['status']] ?? ''}');
    }
  }
  for (final r in seva) {
    add(r['person'], 'seva', '${r['title']}${truthy(r['headcount']) ? ' (${bn(r['headcount'])} জন)' : ''}');
  }
  for (final r in gifts) {
    add(r['person'], 'gift', '${r['title']}${qty(r)}${truthy(r['amount']) ? ' ${tk(r['amount'])}' : ''}');
  }
  for (final r in borrow) {
    add(r['person'], 'lend', '${r['title']}${qty(r)}');
  }
  int weight(String who) => const ['duty', 'task', 'seva'].fold(0, (a, k) => a + (people[who]![k]?.length ?? 0));
  final names = people.keys.toList()..sort((a, b) => weight(b).compareTo(weight(a)));
  final done = task.where((r) => r['status'] == 'done').length, fed = seva.fold(0.0, (a, r) => a + numOf(r['headcount'])), out = borrow.where((r) => r['status'] != 'returned').length;

  return [
    paperSection('আয়োজন: এক নজরে', children: [
      paperTiles([
        ('কর্মসূচি', bn(program.length), 'brand', ''),
        ('দায়িত্ব ও পালা', bn(duty.length), 'brand', '${bn({for (final r in duty) ...peopleOf(r)}.length)} জন দায়িত্বে'),
        ('কাজ সম্পন্ন', '${bn(done)} / ${bn(task.length)}', done == task.length ? 'good' : 'bad', ''),
      ]),
      gapH(10),
      paperTiles([
        ('সেবা ও আপ্যায়ন', bn(seva.length), '', fed > 0 ? 'মোট ${bn(fed)} জন খাওয়ানো' : ''),
        ('দান (সামগ্রী ও মণ্ডপে)', bn(gifts.length), 'good', ''),
        ('ধার ফেরত বাকি', bn(out), out > 0 ? 'bad' : 'good', ''),
      ]),
    ]),
    if (program.isNotEmpty)
      paperSection('কর্মসূচি যা হয়েছে', children: [
        PTable(cols: const [Col('তারিখ', w: 110), Col('সময়', w: 110), Col('কর্মসূচি'), Col('স্থান', w: 140)], rows: [for (final r in program) [day(r), or(hm(r)), str(r['title']), or(str(r['place']))]]),
      ]),
    if (duty.isNotEmpty)
      paperSection('দায়িত্ব ও পালা', note: '${bn(duty.length)}টি', children: [
        PTable(
          cols: const [Col('তারিখ', w: 80), Col('সময়', w: 100), Col('দায়িত্ব'), Col('কে কে'), Col('অবস্থা', w: 76)],
          rows: [
            for (final r in duty)
              [
                day(r),
                or(hm(r), 'সারাদিন'),
                TextSpan(children: [sp(str(r['title'])), if (truthy(r['place'])) sp('\n${r['place']}', s: 11, c: Pc.muted)]),
                or(joinParts([peopleOf(r).join(', '), if (truthy(r['group'])) 'দল: ${r['group']}'])),
                sp(_dst[r['status']] ?? '—', c: r['status'] == 'done' ? Pc.good : Pc.muted),
              ],
          ],
        ),
      ]),
    if (task.isNotEmpty)
      paperSection('প্রস্তুতির কাজ', note: '${bn(done)} / ${bn(task.length)} সম্পন্ন', children: [
        Bar(done, task.length, c: Pc.good, track: Pc.rule),
        gapH(10),
        PTable(
          cols: const [Col('#', w: 36), Col('কাজ'), Col('যাঁরা করেছেন'), Col('তারিখ', w: 80), Col('অবস্থা', w: 80)],
          rows: [
            for (final (i, r) in task.indexed)
              [bn(i + 1), str(r['title']), or(peopleOf(r).join(', ')), day(r), b(_dst[r['status']] ?? 'বাকি', c: r['status'] == 'done' ? Pc.good : r['status'] == 'doing' ? const Color(0xFFB7791F) : Pc.bad)],
          ],
        ),
      ]),
    if (seva.isNotEmpty)
      paperSection('সেবা ও আপ্যায়ন', note: fed > 0 ? 'মোট ${bn(fed)} জন' : '', children: [
        PTable(
          cols: const [Col('তারিখ', w: 80), Col('সেবা'), Col('দায়িত্বে / দাতা'), Col('সময়', w: 100), Col('জন', right: true, w: 60)],
          rows: [for (final r in seva) [day(r), str(r['title']), or(str(r['person'])), or(hm(r)), truthy(r['headcount']) ? bn(r['headcount']) : '—']],
          foot: fed > 0 ? ['', 'মোট', '', '', bn(fed)] : null,
        ),
      ]),
    if (gifts.isNotEmpty)
      paperSection('দানের তালিকা', note: 'তহবিলের টাকার বাইরে', children: [
        PTable(
          cols: const [Col('দাতা', w: 160), Col('কী দিয়েছেন'), Col('উদ্দেশ্য / মাধ্যম')],
          rows: [
            for (final r in gifts)
              [
                str(r['person']),
                '${r['title']}${qty(r)}${truthy(r['amount']) ? ' · ${tk(r['amount'])}' : ''}',
                or(joinParts([if (r['type'] == 'mandap') 'মণ্ডপে: ${str(r['purpose'])}', if (truthy(r['via'])) 'মাধ্যম: ${r['via']}'])),
              ],
          ],
        ),
      ]),
    if (borrow.isNotEmpty)
      paperSection('ধার আনা মালামাল', children: [
        PTable(
          cols: const [Col('কার কাছ থেকে', w: 170), Col('কী'), Col('আনা', right: true, w: 80), Col('ফেরত', right: true, w: 80), Col('অবস্থা', w: 110)],
          rows: [for (final r in borrow) [str(r['person']), str(r['title']), or(qty(r).trim()), bn(r['returnedQty']), _good(r['status'] == 'returned', _st[r['status']] ?? '')]],
        ),
      ]),
    if (names.isNotEmpty)
      paperSection('কে কী করেছেন', note: '${bn(names.length)} জন', children: [
        PTable(
          cols: const [Col('নাম', w: 130), Col('দায়িত্ব ও পালা'), Col('কাজ'), Col('সেবা / দান / ধার'), Col('টাকার দায়িত্ব', right: true, w: 120)],
          rows: [
            for (final name in names)
              () {
                final p = people[name]!;
                String all(String k, [String label = '']) => p[k] == null ? '' : '$label${p[k]!.join('; ')}';
                final role = team.where((t) => t.$1 == name).lastOrNull?.$2, h = holders.where((h) => h['name'] == name).firstOrNull;
                return <Object>[
                  TextSpan(children: [b(name), if (role != null) sp('\n$role', s: 11, c: Pc.muted)]),
                  or(all('duty')),
                  or(all('task')),
                  or(joinParts([all('seva', 'সেবা: '), all('gift', 'দান: '), all('lend', 'ধার দিয়েছেন: ')])),
                  h == null ? '—' : 'নিয়েছেন ${tk(h['received'])}\nখরচ ${tk(h['spent'])}\nহাতে ${tk(h['balance'])}',
                ];
              }(),
          ],
        ),
      ]),
  ];
}
