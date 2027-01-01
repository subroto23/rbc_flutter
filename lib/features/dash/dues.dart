import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';
import 'package:rbc_flutter_professional/features/dash/payslip.dart';
import 'package:rbc_flutter_professional/features/dash/table_image.dart';

/*
 * বকেয়ার তালিকা, বকেয়া ও লেনদেন, নতুন বকেয়া, মাসিক চাঁদা জমা, নিজের মাসিক চাঁদা।
 */

const monthlyRate = 50;

double remainingOf(J d) {
  if (d['remaining'] != null) return numOf(d['remaining']);
  final left = numOf(d['fixedTk']) - numOf(d['paidTk']);
  return left > 0 ? left : 0;
}

String _monthRange(J m, [String Function(String)? f]) {
  final a = str(m['prevMonthName']), b = str(m['currMonthName']), s = f ?? (x) => x;
  return a == b ? s(b) : '${s(a)} — ${s(b)}';
}

const _short = {'জানুয়ারি': 'জানু', 'জানুয়ারী': 'জানু', 'ফেব্রুয়ারি': 'ফেব্রু', 'ফেব্রুয়ারী': 'ফেব্রু', 'এপ্রিল': 'এপ্রি', 'জুলাই': 'জুলা', 'আগস্ট': 'আগ', 'সেপ্টেম্বর': 'সেপ্টে', 'অক্টোবর': 'অক্টো', 'নভেম্বর': 'নভে', 'ডিসেম্বর': 'ডিসে'};
String _shortMonth(String s) {
  final p = s.split(' ');
  return [_short[p.first] ?? p.first, ...p.skip(1)].join(' ');
}

/// গত মাসের আয়-ব্যয় (ব্যাংকে জমা ব্যয় নয়, শুধু সরানো)
class _LastMonth {
  _LastMonth(this.start, this.earns, List<J> out)
      : spends = [for (final e in out) if (e['type'] != 'bank') e],
        bank = out.where((e) => e['type'] == 'bank').fold(0, (s, e) => s + numOf(e['spendValue']));

  final DateTime start;
  final List<J> earns, spends;
  final double bank;

  double get income => earns.fold(0, (s, e) => s + numOf(e['earnValue']));
  double get spent => spends.fold(0, (s, e) => s + numOf(e['spendValue']));
  double get net => income - spent;
  String get label => '${monthsBn[start.month - 1]} ${bnDigits(start.year)}';
  String day(Object? iso) {
    final t = parseWhen(iso);
    return t == null ? '—' : '${bnDigits(t.day)} ${_shortMonth(monthsBn[start.month - 1])}';
  }
}

class DuesOverview extends StatefulWidget {
  const DuesOverview({super.key});

  @override
  State<DuesOverview> createState() => _DuesOverviewState();
}

class _DuesOverviewState extends State<DuesOverview> {
  List<J>? _members, _dues;
  Object? _membersError, _duesError;
  _LastMonth? _month;
  bool _paid = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() => Future.wait([_loadMembers(), _loadDues(), _loadMonth()]);

  Future<void> _loadMembers() async {
    try {
      final list = maps(await call('GET', '/api/month/cada/admin'))..sort((a, b) => numOf(b['monthCount']).compareTo(numOf(a['monthCount'])));
      if (mounted) setState(() {
          _members = list;
          _membersError = null;
        });
    } catch (e) {
      if (mounted) setState(() {
          _members = const [];
          _membersError = e;
        });
    }
  }

  Future<void> _loadDues() async {
    try {
      final list = [for (final d in maps(pageOf(await call('GET', '/due/details/'))['items'])) if (numOf(d['fixedTk']) > numOf(d['paidTk'])) {...d, 'left': numOf(d['fixedTk']) - numOf(d['paidTk'])}]
        ..sort((a, b) => numOf(b['left']).compareTo(numOf(a['left'])));
      if (mounted) setState(() {
          _dues = list;
          _duesError = null;
        });
    } catch (e) {
      if (mounted) setState(() {
          _dues = const [];
          _duesError = e;
        });
    }
  }

  Future<void> _loadMonth() async {
    final t = DateTime.parse(todayIso()), start = DateTime(t.year, t.month - 1), end = DateTime(t.year, t.month, 0);
    final q = {'from': isoDay(start), 'to': isoDay(end), 'sort': 'date', 'order': 'asc'};
    try {
      final lists = await Future.wait([fetchAll('/api/v1/earns', q), fetchAll('/api/v1/spends', q)]);
      if (mounted) setState(() => _month = _LastMonth(start, lists[0], lists[1]));
    } catch (_) {
      // আয়-ব্যয় দেখার অনুমতি না থাকলে এই অংশটি দেখানো হয় না
    }
  }

  List<ReportSection> _report(List<J> owing, List<J> dues, double monthly, double other) {
    final m = _month;
    ReportCol money([Color c = reportRed, double w = 1.05]) => ReportCol('টাকা', w: w, right: true, c: c);
    return [
      ReportSection(
        heading: 'মাসিক চাঁদার বকেয়া',
        note: '${bn(owing.length)} জন · মোট ${taka(monthly)}',
        cols: [const ReportCol('ক্রম', w: .6), const ReportCol('নাম', w: 1.7), const ReportCol('বকেয়ার সময়কাল', w: 2.1), const ReportCol('মাস', w: .7, right: true), money()],
        rows: [for (final (i, x) in owing.indexed) [bn(i + 1), str(x['name']), _monthRange(x, _shortMonth), bn(x['monthCount']), taka(numOf(x['monthCount']) * monthlyRate)]],
        totals: ['', 'মোট', '', '', taka(monthly)],
        empty: 'কোনো মাসিক চাঁদা বকেয়া নেই',
      ),
      ReportSection(
        heading: 'অন্যান্য বকেয়া',
        note: '${bn(dues.length)} জন · মোট ${taka(other)}',
        cols: const [ReportCol('ক্রম', w: .6), ReportCol('নাম', w: 2.1), ReportCol('উৎস', w: 1.6), ReportCol('বকেয়া', w: 1.4, right: true, c: reportRed)],
        rows: [for (final (i, d) in dues.indexed) [bn(i + 1), str(d['name']), truthy(d['source']) ? str(d['source']) : '—', taka(d['left'])]],
        totals: ['', 'মোট', '', taka(other)],
        empty: 'অন্য কোনো বকেয়া নেই',
      ),
      if (m != null) ...[
        ReportSection(
          heading: '${m.label} — আয়',
          note: '${bn(m.earns.length)} টি এন্ট্রি',
          banner: ('${m.label} মাসের আয়-ব্যয়', [('মোট আয়', taka(m.income), reportGreen), ('মোট ব্যয়', taka(m.spent), reportRed), (m.net >= 0 ? 'উদ্বৃত্ত' : 'ঘাটতি', taka(m.net.abs()), m.net >= 0 ? reportNavy : reportRed)]),
          cols: [const ReportCol('তারিখ', w: .95), const ReportCol('জমাদানকারী', w: 1.5), const ReportCol('বিবরণ', w: 1.9), money(reportGreen)],
          rows: [for (final e in m.earns) [m.day(e['earnDate']), str(e['senderName']), str(e['earnDetails']), taka(e['earnValue'])]],
          totals: ['', 'মোট আয়', '', taka(m.income)],
          empty: 'এই মাসে কোনো আয় নেই',
        ),
        ReportSection(
          heading: '${m.label} — ব্যয়',
          note: m.bank > 0 ? 'ব্যাংকে জমা ${taka(m.bank)} (ব্যয় নয়)' : '${bn(m.spends.length)} টি এন্ট্রি',
          cols: [const ReportCol('তারিখ', w: .95), const ReportCol('ব্যয়কারী', w: 1.5), const ReportCol('বিবরণ', w: 1.9), money()],
          rows: [for (final e in m.spends) [m.day(e['spendDate']), str(e['spenderName']), str(e['spendDetails']), taka(e['spendValue'])]],
          totals: ['', 'মোট ব্যয়', '', taka(m.spent)],
          empty: 'এই মাসে কোনো ব্যয় নেই',
        ),
      ],
    ];
  }

  Widget _tile(int i, String label, String value) {
    const colors = [Color(0xFFDC2626), Color(0xFF4F46E5), Color(0xFFD97706), Color(0xFF059669)];
    const icons = ['wallet', 'calendar', 'ledger', 'users'];
    return box(
      Stack(children: [
        Positioned(left: 0, top: 0, bottom: 0, child: Container(width: 4, color: colors[i])),
        Padding(
          padding: pa(12),
          child: hs([
            iconBox(icons[i], size: 36, icon_: 20, bg: colors[i].withValues(alpha: .1), c: colors[i]),
            ex(vs([T(label, s: 12, w: 500, c: C.muted, max: 1), T(value, s: 18, lh: 27, w: 700, c: i == 0 ? C.danger : null, max: 1)])),
          ], gap: 10),
        ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      clip: true,
    );
  }

  Widget _list({required Color color, required String icon, required String title, required int count, required double total, required List<Widget> rows, required Widget? none, Widget? foot}) => box(
        vs([
          Container(height: 4, color: color),
          Padding(
            padding: pd(16, 12),
            child: hs([
              iconBox(icon, size: 40, icon_: 20, bg: color.withValues(alpha: .1), c: color),
              ex(vs([T(title, s: 16, w: 700, max: 1), T('${bn(count)} জন বকেয়াদার', s: 12, c: C.muted)])),
              vs([T('মোট বকেয়া', s: 11, c: C.muted), T(taka(total), s: 18, w: 700, c: C.danger)], x: CrossAxisAlignment.end),
            ], gap: 12),
          ),
          if (none != null) box(none, border: topLine()) else for (final r in rows) box(r, border: topLine(), p: pd(16, 10)),
          if (foot != null) foot,
        ]),
        bg: C.surface,
        bd: C.line,
        r: 16,
        clip: true,
      );

  Widget _person(int i, String name, String sub, {String amount = '', String badge_ = '', Color? c}) => hs([
        SizedBox(width: 24, child: T(bn(i + 1), s: 12, c: C.muted, align: TextAlign.center)),
        ex(vs([T(name, s: 15.2, lh: 21, w: 600, max: 1), if (sub.isNotEmpty) T(sub, s: 12, lh: 18, c: C.muted, max: 1)])),
        vs([
          if (amount.isEmpty) chip('হালনাগাদ', 'success') else T(amount, w: 700, s: 16, c: C.danger),
          if (badge_.isNotEmpty) pill(badge_, s: 11, bg: c!.withValues(alpha: .1), c: c, p: pd(7, 0)),
        ], x: CrossAxisAlignment.end),
      ], gap: 12);

  Widget _none(String t) => Padding(padding: pd(16, 28), child: T(t, s: 14, c: C.muted, align: TextAlign.center));

  @override
  Widget build(BuildContext context) {
    final members = _members ?? const <J>[], dues = _dues ?? const <J>[];
    final owing = [for (final m in members) if (numOf(m['monthCount']) > 0) m];
    final shown = _paid ? members : owing;
    final monthly = owing.fold<double>(0, (s, m) => s + numOf(m['monthCount']) * monthlyRate), other = dues.fold<double>(0, (s, d) => s + numOf(d['left']));
    final ready = _members != null && _dues != null;
    final m = _month;
    const violet = Color(0xFF4F46E5), amber = Color(0xFFD97706);
    Widget fin(String l, double v, Color? c) => vs([T(l, s: 12, c: C.muted), T(taka(v), s: 16, w: 700, c: c)], x: CrossAxisAlignment.end);
    return DashBody(onRefresh: _load, children: [
      Head(
        'বকেয়ার তালিকা',
        sub: 'ক্লাব সদস্যদের মাসিক চাঁদা এবং গ্রামবাসী ও ক্লাবের অন্যান্য বকেয়া — এক তালিকায়',
        actions: [
          if (ready)
            ReportButton(
              title: m == null ? 'বকেয়ার তালিকা' : 'বকেয়ার তালিকা ও ${m.label} মাসের আয়-ব্যয়',
              sub: 'সর্বমোট বকেয়া ${taka(monthly + other)}',
              sections: () => _report(owing, dues, monthly, other),
            ),
        ],
      ),
      if (!ready)
        const Loading(rows: 8)
      else
        vs([
          grid([
            _tile(0, 'সর্বমোট বকেয়া', taka(monthly + other)),
            _tile(1, 'মাসিক চাঁদা', taka(monthly)),
            _tile(2, 'অন্যান্য বকেয়া', taka(other)),
            _tile(3, 'মোট বকেয়াদার', '${bn(owing.length + dues.length)} জন'),
          ]),
          if (m != null)
            panel(
              vs([
                hs([
                  iconBox('coins', size: 36, bg: const Color(0x1A059669), c: C.success),
                  ex(vs([T('গত মাসের হিসাব (ছবিতেও থাকবে)', s: 12, c: C.muted), T(m.label, s: 17, lh: 26, w: 700)])),
                ], gap: 12),
                wr([fin('আয় (${bn(m.earns.length)})', m.income, C.success), fin('ব্যয় (${bn(m.spends.length)})', m.spent, C.danger), fin(m.net >= 0 ? 'উদ্বৃত্ত' : 'ঘাটতি', m.net.abs(), null)], gap: 16, m: WrapAlignment.end),
              ], gap: 12),
              p: pd(16, 12),
            ),
          _list(
            color: violet,
            icon: 'calendar',
            title: '১. মাসিক চাঁদার বকেয়া',
            count: owing.length,
            total: monthly,
            none: _membersError != null ? _none('মাসিক চাঁদার তথ্য লোড করা যায়নি') : shown.isEmpty ? _none('কোনো মাসিক চাঁদা বকেয়া নেই') : null,
            rows: [
              for (final (i, x) in shown.indexed)
                numOf(x['monthCount']) > 0
                    ? _person(i, str(x['name']), _monthRange(x), amount: taka(numOf(x['monthCount']) * monthlyRate), badge_: '${bn(x['monthCount'])} মাস', c: dl(const Color(0xFF4338CA), const Color(0xFFA5B4FC)))
                    : _person(i, str(x['name']), ''),
            ],
            foot: members.length == owing.length
                ? null
                : box(Check(value: _paid, onChange: (v) => setState(() => _paid = v), child: T('হালনাগাদ সদস্যদেরও দেখান (${bn(members.length - owing.length)} জন)', s: 14, c: C.muted)), border: topLine(), p: pd(16, 12)),
          ),
          _list(
            color: amber,
            icon: 'ledger',
            title: '২. অন্যান্য বকেয়া',
            count: dues.length,
            total: other,
            none: _duesError != null ? _none('অন্যান্য বকেয়ার তথ্য লোড করা যায়নি') : dues.isEmpty ? _none('অন্য কোনো বকেয়া নেই') : null,
            rows: [for (final (i, d) in dues.indexed) _person(i, str(d['name']), str(d['source']), amount: taka(d['left']))],
          ),
        ], gap: 24),
    ]);
  }
}

/// সদস্যের নিজের মাসিক চাঁদা, নতুন বছর আগে
/// নিজের কত মাসের চাঁদা বাকি। সার্ভার অগ্রিম মাসও ধনাত্মক পাঠায়, তাই জমা মাস গুনে অগ্রিম হলে ০ ধরা হয়।
int dueMonthsOf(J d, {DateTime? now}) {
  final t = now ?? DateTime.parse(todayIso()), all = 12 * (t.year - 2015) + t.month;
  final paid = [for (final y in d['payment'] is List ? d['payment'] as List : const []) if (y is List) y.length].fold(0, (a, b) => a + b);
  return paid >= all ? 0 : numOf(d['monthCount']).toInt();
}

class MyMonthly extends StatefulWidget {
  const MyMonthly({super.key});

  @override
  State<MyMonthly> createState() => _MyMonthlyState();
}

class _MyMonthlyState extends State<MyMonthly> {
  List<List<Object?>>? _years;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = mapOf(await call('GET', '/api/month/cada/'))['payment'];
      if (mounted) setState(() {
          _years = [for (final y in p is List ? p : const []) y is List ? y : const []];
          _error = null;
        });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  static bool _isPaid(Object? v) => '${v ?? ''}'.trim().isNotEmpty && '$v'.trim() != '0';

  Widget _year(int year, List<Object?> months) {
    const names = ['জানু', 'ফেব্রু', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টে', 'অক্টো', 'নভে', 'ডিসে'];
    final paid = months.where(_isPaid).length;
    return panel(
      vs([
        hs([ex(T(bnDigits(year), s: 18, lh: 27, w: 700)), chip('${bn(paid)}/১২ মাস', paid == 12 ? 'success' : 'brand')]),
        grid([
          for (var i = 0; i < 12; i++)
            () {
              final v = i < months.length ? months[i] : null, ok = _isPaid(v);
              return box(
                vs([
                  T(names[i], s: 11, c: C.muted, align: TextAlign.center),
                  T(ok ? (num.tryParse('$v'.trim()) == null ? '$v' : bn(v)) : '—', s: 14, w: 700, c: ok ? C.success : C.muted, align: TextAlign.center, max: 1),
                ], gap: 2),
                bg: ok ? C.success.withValues(alpha: .08) : null,
                bd: ok ? C.success.withValues(alpha: .35) : C.line,
                r: 12,
                p: pa(8),
              );
            }(),
        ], cols: 4),
      ], gap: 12),
      p: pa(16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = _years;
    return DashBody(onRefresh: _load, children: [
      const Head('আমার মাসিক চাঁদা', sub: 'প্রতি মাসে প্রদানকৃত চাঁদার হিসাব'),
      if (years == null)
        _error == null ? const Loading() : loadFailed(_error!, _load)
      else if (years.isEmpty)
        const Nothing('এখনো কোনো চাঁদার তথ্য নেই')
      else
        vs([for (final (i, y) in years.indexed) _year(2014 + years.length - i, y)], gap: 16),
    ]);
  }
}

class DuesLedger extends StatefulWidget {
  const DuesLedger({super.key, required this.me, required this.go});

  final Me me;
  final void Function(String tab) go;

  @override
  State<DuesLedger> createState() => _DuesLedgerState();
}

class _DuesLedgerState extends State<DuesLedger> {
  final _paging = Paging(sort: 'created', filters: {'status': ''});

  Future<void> _open(J d, Future<void> Function() reload) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueScreen(id: idOf(d))));
    if (mounted) await reload();
  }

  Future<void> _delete(J d, Future<void> Function() reload) async {
    if (!await confirmAction(title: '${d['name']} এর হিসাব মুছবেন?', text: 'এই বকেয়া এবং এর সব লেনদেনের ইতিহাস তালিকা থেকে মুছে যাবে।', confirmText: 'হ্যাঁ, মুছুন')) return;
    try {
      await call('DELETE', '/due/details/${idOf(d)}');
      notifySuccess('মুছে ফেলা হয়েছে');
      await reload();
    } catch (e) {
      notifyError(e);
    }
  }

  Future<PadData> _pad(String from, String to) async {
    final list = await fetchAll('/due/details', {'q': _paging.q, 'status': _paging.f('status'), 'from': from, 'to': to, 'sort': 'name', 'order': 'asc'});
    double sum(String k) => list.fold(0, (s, d) => s + numOf(d[k]));
    return PadData(
      cols: const [PadCol('#'), PadCol('নাম'), PadCol('বিবরণ'), PadCol('প্রদান', right: true), PadCol('জমা', right: true), PadCol('বাকি', right: true)],
      rows: [for (final (i, d) in list.indexed) [bn(i + 1), str(d['name']), str(d['source']), taka(d['fixedTk']), taka(d['paidTk']), taka(remainingOf(d))]],
      totals: ['', 'মোট', '', taka(sum('fixedTk')), taka(sum('paidTk')), taka(sum('fixedTk') - sum('paidTk'))],
    );
  }

  @override
  Widget build(BuildContext context) => PagedView(
        paging: _paging,
        load: (p) => call('GET', '/due/details/?${p.query}'),
        hint: 'নাম বা বিবরণ দিয়ে খুঁজুন',
        unit: 'টি হিসাব',
        empty: 'কোনো বকেয়া পাওয়া যায়নি',
        sorts: const [('created', 'যোগ করার সময়', 'পুরনো আগে', 'নতুন আগে'), ('updated', 'শেষ লেনদেন', 'পুরনো আগে', 'সাম্প্রতিক আগে'), ('fixed', 'প্রদান', ascText, descText), ('paid', 'জমা', ascText, descText), ('name', 'নাম', 'অ থেকে হ', 'হ থেকে অ')],
        filters: (p, set) => segmented(const {'': 'সব', 'open': 'বাকি আছে', 'cleared': 'পরিশোধিত'}, p.f('status'), (v) => set(() => p.filters['status'] = v)),
        exports: (p) => [PadButton(title: 'বকেয়া ও লেনদেনের হিসাব', note: const {'open': 'শুধু বাকি আছে', 'cleared': 'শুধু পরিশোধিত'}[p.f('status')] ?? '', from: p.from, to: p.to, load: _pad)],
        head: (data, ready) {
          final s = mapOf(data['summary']), given = numOf(s['fixed']), paid = numOf(s['paid']);
          final open = [for (final d in maps(data['items'])) if (remainingOf(d) > 0) d];
          double sum(String k) => open.fold(0, (t, d) => t + numOf(d[k]));
          return [
            Head('বকেয়া ও লেনদেন', sub: 'কারো নাম চাপলে তার জমা, প্রদান, উঠানো ও পুরো ইতিহাস দেখা যাবে।', actions: [
              ReportButton(
                title: 'বকেয়ার তালিকা',
                sub: 'এই পাতার বকেয়া · সব মিলিয়ে বাকি ${taka(given - paid)}',
                sections: () => [
                  ReportSection(
                    cols: const [ReportCol('#', w: .5), ReportCol('নাম', w: 2.6), ReportCol('বিবরণ', w: 2.4), ReportCol('প্রদান', w: 1.5, right: true), ReportCol('জমা', w: 1.5, right: true), ReportCol('বাকি', w: 1.6, right: true, c: Color(0xFFD9403A))],
                    rows: [for (final (i, d) in open.indexed) [bn(i + 1), str(d['name']), truthy(d['source']) ? str(d['source']) : '—', taka(d['fixedTk']), taka(d['paidTk']), taka(remainingOf(d))]],
                    totals: ['', 'মোট (এই পাতা)', '', taka(sum('fixedTk')), taka(sum('paidTk')), taka(sum('fixedTk') - sum('paidTk'))],
                  ),
                ],
              ),
            ]),
            grid([statTile('মোট প্রদান', ready ? taka(given) : '…'), statTile('মোট জমা', ready ? taka(paid) : '…', c: C.success), statTile('মোট বাকি', ready ? taka(given - paid) : '…', c: C.danger)], cols: 3),
            gapH(20),
          ];
        },
        rows: (items, _, reload) => rowsCard([
          for (final (i, d) in items.indexed)
            stackRow(
              i: i,
              title: str(d['name']),
              onTap: () => _open(d, reload),
              end: chip(remainingOf(d) > 0 ? taka(remainingOf(d)) : 'পরিশোধিত', remainingOf(d) > 0 ? 'danger' : 'success'),
              sub: joinParts([d['source'], 'প্রদান ${taka(d['fixedTk'])}', 'জমা ${taka(d['paidTk'])}']),
              act: [
                Btn.soft('লেনদেন', p: pd(14, 8), onTap: () => _open(d, reload)),
                if (widget.me.can('dues:delete')) IconBtn(onTap: () => _delete(d, reload), icon: 'trash', iconSize: 16, size: 34, label: 'মুছুন'),
              ],
            ),
        ]),
      );
}

const _acts = {
  'deposit': ('জমা', 'টাকা জমা নিন', 'বকেয়াকারী টাকা ফেরত দিলে জমা করুন। বাকি কমবে।', 'success'),
  'give': ('প্রদান', 'আরও টাকা প্রদান', 'ক্লাব থেকে নতুন করে টাকা দিলে প্রদান করুন। বাকি বাড়বে।', 'accent'),
  'withdraw': ('উঠানো', 'জমা থেকে টাকা উঠান', 'জমাকৃত টাকা থেকে ফেরত/উঠিয়ে নিলে ব্যবহার করুন। বাকি বাড়বে।', 'danger'),
};

/// একজনের বকেয়ার খাতা: জমা, প্রদান, উঠানো ও পুরো ইতিহাস
class DueScreen extends StatelessWidget {
  const DueScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => Column(children: [
            TopBar(title: 'বকেয়া ও লেনদেন', subtitle: 'ড্যাশবোর্ড', onBack: () => Navigator.maybePop(context)),
            ex(WithMe(builder: (_, me) => _DueBody(id: id, me: me))),
          ]),
        ),
      );
}

class _DueBody extends StatefulWidget {
  const _DueBody({required this.id, required this.me});

  final String id;
  final Me me;

  @override
  State<_DueBody> createState() => _DueBodyState();
}

class _DueBodyState extends State<_DueBody> {
  J? _data;
  Object? _error;
  String _type = 'deposit', _amount = '', _note = '', _date = todayIso();
  bool _busy = false;

  String get _path => '/due/details/${widget.id}/transactions';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = mapOf(mapOf(await call('GET', _path))['payload']);
      if (mounted) setState(() {
          _data = d;
          _error = null;
        });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _save() async {
    final v = numOf(_amount);
    if (v <= 0) return notifyError('সঠিক টাকার পরিমাণ লিখুন');
    setState(() => _busy = true);
    try {
      await call('POST', _path, {'type': _type, 'amount': v, 'note': _note.trim(), 'date': _date});
      notifySuccess('${_acts[_type]!.$1} সংরক্ষণ হয়েছে');
      _amount = _note = '';
      await _load();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _undo(J tx) async {
    if (_busy) return;
    if (!await confirmAction(title: 'লেনদেনটি বাতিল করবেন?', text: '${_acts[tx['type']]?.$1 ?? ''} ${taka(numOf(tx['amount']).abs())} এর বিপরীতে একটি সংশোধনী এন্ট্রি যোগ হবে। ইতিহাস মুছবে না।', confirmText: 'বাতিল করুন')) return;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      await call('POST', '$_path/${idOf(tx)}/reverse');
      notifySuccess('লেনদেনটি বাতিল হয়েছে');
      await _load();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _form(double remaining) {
    final (label, title, help, _) = _acts[_type]!;
    final v = numOf(_amount);
    return formCard([
      segmented({for (final e in _acts.entries) e.key: e.value.$1}, _type, (x) => setState(() => _type = x)),
      vs([T(title, s: 18, lh: 27, w: 700), T(help, s: 14, c: C.muted)]),
      Amount(value: _amount, onChanged: (x) => setState(() => _amount = x)),
      field('তারিখ', DateInput(value: _date, onChanged: (x) => setState(() => _date = x))),
      field('মন্তব্য (ঐচ্ছিক)', Input(value: _note, maxLength: 300, hint: 'যেমন: নগদ / বিকাশ', onChanged: (x) => _note = x)),
      if (v > 0) box(TR([sp('সংরক্ষণের পর বাকি থাকবে '), b(taka(_type == 'deposit' ? remaining - v : remaining + v))], s: 14), bg: C.brandA(.05), r: 12, p: pd(16, 12)),
      saveBtn('$label সংরক্ষণ করুন', _save, busy: _busy),
    ]);
  }

  Widget _tx(J tx, bool write) {
    final meta = _acts[tx['type']] ?? _acts['deposit']!, off = truthy(tx['reversedBy']), fix = truthy(tx['reversalOf']);
    final after = mapOf(tx['after']);
    return Opacity(
      opacity: off ? .5 : 1,
      child: Padding(
        padding: pd(16, 14),
        child: vs([
          hs([
            chip(fix ? 'সংশোধন' : meta.$1, fix ? 'muted' : meta.$4),
            ex(vs([
              T(taka(numOf(tx['amount']).abs()), s: 16, w: 600, deco: off ? TextDecoration.lineThrough : null),
              T(joinParts([dateBn(tx['date'], Df.dMLy), tx['note'], mapOf(tx['createdBy'])['name']]), s: 12, c: C.muted, max: 2),
            ])),
            if (after.isNotEmpty) vs([T('বাকি', s: 12, c: C.muted), T(taka(after['remaining']), s: 14, w: 700)], x: CrossAxisAlignment.end),
            if (write && !off && !fix && after.isNotEmpty) IconBtn(onTap: () => _undo(tx), icon: 'undo', iconSize: 16, size: 32, label: 'বাতিল করুন'),
          ], gap: 12),
          if (off) T('বাতিল · ${dateBn(tx['reversedAt'], Df.dMLyt)}', s: 12, c: C.muted),
        ], gap: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) return DashBody(children: [_error == null ? const Loading() : loadFailed(_error!, _load)]);
    final due = mapOf(d['due']), history = maps(d['history']), left = remainingOf(due);
    final write = widget.me.can('dues:update');
    return DashBody(onRefresh: _load, children: [
      Head(str(due['name']), sub: str(due['source']), big: true),
      grid([statTile('মোট প্রদান', taka(due['fixedTk'])), statTile('মোট জমা', taka(due['paidTk']), c: C.success), statTile('বর্তমান বাকি', taka(left), c: left > 0 ? C.danger : C.success)], cols: 3),
      gapH(24),
      if (write) ...[_form(left), gapH(24)],
      box(
        vs([
          box(hs([const Ic('history'), ex(const T('লেনদেনের ইতিহাস', s: 17, lh: 26, w: 700)), chip('${bn(history.length)} টি', 'muted')], gap: 8), border: bottomLine(), p: pd(16, 14)),
          if (history.isEmpty) Padding(padding: pa(32), child: T('এখনও কোনো লেনদেন নেই', s: 14, c: C.muted, align: TextAlign.center)) else divided([for (final tx in history) _tx(tx, write)]),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 16,
        clip: true,
      ),
    ]);
  }
}

class NewDue extends StatefulWidget {
  const NewDue({super.key});

  @override
  State<NewDue> createState() => _NewDueState();
}

class _NewDueState extends State<NewDue> {
  String _name = '', _source = '', _fixed = '', _paid = '';
  bool _busy = false;

  Future<void> _save() async {
    if (_name.trim().isEmpty) return notifyError('বকেয়াকারীর নাম লিখুন');
    if (numOf(_fixed) <= 0) return notifyError('সঠিক টাকার পরিমাণ লিখুন');
    setState(() => _busy = true);
    try {
      final r = mapOf(await call('POST', '/due/details/create', {'name': _name.trim(), 'source': _source.trim(), 'fixedTk': numOf(_fixed), 'paidTk': numOf(_paid)}));
      notifySuccess('বকেয়া তৈরি হয়েছে');
      _name = _source = _fixed = _paid = '';
      final id = str(mapOf(r['payload'])['insertedId']);
      if (mounted && id.isNotEmpty) Navigator.push(context, MaterialPageRoute<void>(builder: (_) => DueScreen(id: id)));
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(children: [
        const Head('নতুন বকেয়া', sub: 'পরবর্তী সব জমা, প্রদান ও উঠানো লেনদেন পাতা থেকে করা যাবে।'),
        formCard([
          field('বকেয়াকারীর নাম', Input(value: _name, maxLength: 120, onChanged: (v) => _name = v)),
          field('বকেয়ার বিবরণ', Input(value: _source, lines: 3, maxLength: 500, onChanged: (v) => _source = v)),
          Amount(label: 'প্রদানকৃত (বকেয়ার) পরিমাণ', value: _fixed, onChanged: (v) => setState(() => _fixed = v)),
          field('ইতিমধ্যে জমা (ঐচ্ছিক)', Input(value: _paid, number: true, allow: moneyChars, hint: '0', onChanged: (v) => _paid = v)),
          saveBtn('বকেয়া তৈরি করুন', _save, busy: _busy),
        ]),
      ]);
}

/// জমার টাকা কত মাসের চাঁদা (১০ টাকা বা কম ধরা হয় না)
int monthsFor(double amount, int rate) => amount > 10 ? amount ~/ rate : 0;

class MonthlyPay extends StatefulWidget {
  const MonthlyPay({super.key, required this.me});

  final Me me;

  @override
  State<MonthlyPay> createState() => _MonthlyPayState();
}

class _MonthlyPayState extends State<MonthlyPay> {
  List<J> _members = const [];
  Object? _error;
  String _who = '', _paid = '', _off = '';
  int _rate = 50;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // সদস্য তালিকা; অনুমতি পাওয়া ম্যানেজার পুরো ব্যবহারকারীর তালিকা পান না, তাই চাঁদার তালিকা থেকে
      final list = widget.me.admin
          ? [for (final m in maps(pageOf(await call('GET', '/api/auth/user'))['items'])) if (const ['rbc', 'moderator', 'admin'].contains(m['role'])) m]
          : maps(await call('GET', '/api/month/cada/admin'));
      if (mounted) setState(() {
          _members = list;
          _error = null;
        });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _save() async {
    final pay = monthsFor(numOf(_paid), _rate), off = monthsFor(numOf(_off), _rate);
    if (_who.isEmpty) return notifyError('সদস্য নির্বাচন করুন');
    if (pay == 0 && off == 0) return notifyError('কমপক্ষে এক মাসের (${taka(_rate)}) টাকা লিখুন');
    setState(() => _busy = true);
    try {
      final r = mapOf(await call('POST', '/api/month/cada/create', {'pay': pay, 'discount': off, 'email': _who, 'perValue': _rate}));
      notifySuccess('চাঁদা আপডেট হয়েছে');
      final name = truthy(mapOf(r['member'])['name']) ? str(mapOf(r['member'])['name']) : str(_members.where((m) => m['email'] == _who).firstOrNull?['name']);
      _paid = _off = '';
      if (mounted && truthy(r['period']) && numOf(r['paidMonths']) > 0) {
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PayslipScreen(monthly: {...r, 'name': name.isEmpty ? _who : name}, receiver: widget.me.name)));
      }
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pay = monthsFor(numOf(_paid), _rate), off = monthsFor(numOf(_off), _rate);
    return DashBody(children: [
      const Head('মাসিক চাঁদা জমা', sub: 'সদস্যের প্রদানকৃত মাসিক চাঁদা হালনাগাদ করুন'),
      if (_error != null) Padding(padding: po(b: 16), child: loadFailed(_error!, _load)),
      formCard([
        field('সদস্য', Pick(value: _who, hint: 'নাম খুঁজুন বা বাছাই করুন', onChange: (v) => setState(() => _who = v), options: [for (final m in _members) Opt(truthy(m['name']) ? str(m['name']) : str(m['email']), value: str(m['email']), hint: truthy(m['name']) ? str(m['email']) : '')])),
        field('প্রতি মাসের চাঁদা', segmented({for (final r in const [50, 100, 150, 200]) '$r': taka(r)}, '$_rate', (v) => setState(() => _rate = int.parse(v)))),
        Amount(label: 'জমার পরিমাণ', value: _paid, onChanged: (v) => setState(() => _paid = v), hint: pay > 0 ? '${bn(pay)} মাসের চাঁদা' : 'বাংলা বা ইংরেজি সংখ্যা লেখা যাবে'),
        Amount(label: 'ছাড়ের পরিমাণ (ঐচ্ছিক)', sign: false, value: _off, onChanged: (v) => setState(() => _off = v), hint: off > 0 ? '${bn(off)} মাস ছাড়' : 'ছাড় না থাকলে খালি রাখুন'),
        saveBtn('চাঁদা সংরক্ষণ করুন', _save, busy: _busy),
        T('সংরক্ষণের পর রশিদ তৈরির অপশন নিজে থেকেই আসবে।', s: 12, c: C.muted, align: TextAlign.center),
      ], gap: 22),
    ]);
  }
}
