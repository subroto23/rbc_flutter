import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/charts.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/entries_tab.dart';
import 'package:rbc_flutter_professional/features/fund/plan_tab.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';

typedef OpenPlan = void Function(String section, [bool add]);

/// এক নজরে: হাতে কত, আয়-ব্যয়, বাকি, অগ্রগতি; তার নিচে শর্টকাট ও আয়োজন।
class Glance extends StatefulWidget {
  const Glance({super.key, required this.scope, required this.canWrite, required this.openPlan});

  final FundScope scope;
  final bool canWrite;
  final OpenPlan openPlan;

  @override
  State<Glance> createState() => _GlanceState();
}

class _GlanceState extends State<Glance> {
  J? _plan;

  @override
  void initState() {
    super.initState();
    FundApi.plan(widget.scope.id).then((p) {
      if (mounted) setState(() => _plan = p);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope, t = scope.totals, event = scope.event, go = scope.go, openPlan = widget.openPlan;
    final pending = numOf(scope.data['pending']).toInt(), questions = numOf(scope.data['questions']).toInt();
    final income = numOf(t['income']), expense = numOf(t['expense']), budget = numOf(t['budget']), pledged = numOf(t['pledged']);
    final open = !scope.locked && (event['status'] != 'closed' || scope.manager);
    final boss = open && scope.manager, team = open && scope.member;
    final adv = numOf(t['advanceOpen']);
    final closed = event['status'] == 'closed';
    final actions = <(String, String, Color, VoidCallback, int)>[
      if (widget.canWrite) ...[
        ('up', 'আয় লিখুন', tw('emerald', 600), () => scope.openEntry(preset: {'kind': 'income'}), 0),
        ('down', 'ব্যয় লিখুন', tw('rose', 600), () => scope.openEntry(preset: {'kind': 'expense'}), 0),
      ],
      ('users', widget.canWrite ? 'চাঁদা আদায়' : 'চাঁদা', tw('sky', 600), () => go('pledges'), 0),
      ('list', 'ফর্দ', tw('amber', 500), () => go('items'), 0),
      ('ledger', 'লেনদেন', tw('indigo', 600), () => go('entries'), 0),
      ('wallet', 'কার হাতে', tw('teal', 600), () => go('cash'), 0),
      ('doc', 'রিপোর্ট', tw('slate', 600), () => go('report'), 0),
      ('chat', 'প্রশ্ন করুন', const Color(0xFF1D4ED8), () => scope.ask(null), 0),
      if (scope.manager) ('check', 'অনুমোদন', tw('orange', 500), () => go('review'), pending),
      ('calendar', 'আয়োজন', tw('fuchsia', 600), () => openPlan('today'), 0),
      if (boss) ('clock', 'কর্মসূচি যোগ', tw('pink', 600), () => openPlan('program', true), 0),
      if (boss) ('shield', 'দায়িত্ব দিন', tw('purple', 600), () => openPlan('duty', true), 0),
      if (boss) ('check', 'কাজ দিন', tw('lime', 600), () => openPlan('task', true), 0),
      if (team) ('heart', 'দান লিখুন', tw('rose', 500), () => openPlan('gift', true), 0),
      if (team) ('store', 'ধার লিখুন', tw('yellow', 600), () => openPlan('borrow', true), 0),
      if (isOpenPage(event)) ('share', 'খোলা পাতা', tw('emerald', 600), () => openLink(context, '/suchi/${scope.id}'), 0),
      ('shield', 'কমিটি', tw('violet', 600), () => go('team'), 0),
      ('book', 'নির্দেশিকা', tw('cyan', 700), () => go('help'), 0),
    ];
    return vs([
      box(
        vs([
          Padding(
            padding: po(l: 16, r: 16, t: 16, b: 12),
            child: hs([
              ex(vs([
                T('তহবিলে এখন আছে', s: 12, lh: 20.4, w: 500, c: C.muted),
                Padding(padding: po(t: 2), child: T(taka(t['cash']), s: 32, lh: 40, w: 700, track: -.8, max: 1, c: numOf(t['cash']) < 0 ? tw('rose', 600) : null)),
              ])),
              badge(
                eventStatus[event['status']] ?? str(event['status']),
                bg: closed ? dl(tw('slate', 100), tw('slate', 500, .15)) : tint('emerald'),
                c: closed ? dl(tw('slate', 600), tw('slate', 300)) : tone('emerald', 700, 300),
              ),
            ], gap: 12, x: top),
          ),
          box(
            statRow([
              ('মোট আয়', taka(income), tw('emerald', 500)),
              ('মোট ব্যয়', taka(expense), tw('rose', 500)),
              (adv != 0 ? 'অগ্রিম বাকি' : 'চাঁদা বাকি', taka(adv != 0 ? adv : t['pledgeDue']), tw('amber', 500)),
            ]),
            border: Border(top: BorderSide(color: C.line), bottom: BorderSide(color: C.line)),
          ),
          if (budget > 0 || pledged > 0)
            Padding(
              padding: pd(16, 12),
              child: vs([
                if (budget > 0) _meter('বাজেটের খরচ', expense, budget, expense > budget ? tw('rose', 500) : C.solid, (expense / budget * 100).round()),
                if (pledged > 0) _meter('চাঁদা আদায়', numOf(t['pledgePaid']), pledged, tw('sky', 500), pct(numOf(t['pledgePaid']), pledged).round()),
              ], gap: 12),
            )
          else
            gapH(4),
          if (truthy(event['campaign'])) box(T('প্রণামীর তালিকা যুক্ত: ${mapOf(event['campaign'])['title']}', s: 11.5, c: C.muted, max: 1), border: topLine(), p: pd(16, 8)),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 16,
      ),
      if (scope.manager && pending > 0)
        Tap(
          onTap: () => go('review'),
          child: box(
            hs([
              iconBox('check', r: 8, bg: tw('amber', 500), c: Colors.white),
              ex(TR([b('${bn(pending)}টি এন্ট্রি অনুমোদনের অপেক্ষায়'), sp('\nদেখে অনুমোদন দিন বা বাতিল করুন', c: C.muted)], s: 14)),
              const Ic('arrowRight', size: 18),
            ], gap: 12),
            r: 12,
            bd: dl(tw('amber', 300), tw('amber', 500, .4)),
            bg: tint('amber'),
            p: pd(14, 12),
          ),
        ),
      if (questions > 0)
        Tap(
          onTap: () => go('questions'),
          child: box(
            hs([
              iconBox('chat', r: 8, bg: const Color(0xFF1D4ED8), c: Colors.white),
              ex(TR([
                b(scope.member ? 'হিসাব নিয়ে ${bn(questions)}টি নতুন বার্তা' : 'আপনার প্রশ্নের জবাব এসেছে'),
                sp(scope.member ? '\nদেখে জবাব দিন' : '\nদেখতে চাপুন', c: C.muted),
              ], s: 14)),
              const Ic('arrowRight', size: 18),
            ], gap: 12),
            r: 12,
            bd: C.line,
            bg: C.surface,
            p: pd(14, 12),
          ),
        ),
      const WhatsAppJoin(),
      box(
        vs([
          Padding(padding: po(l: 8, b: 8), child: T('শর্টকাট', s: 12, lh: 20.4, w: 600, c: C.muted)),
          grid([
            for (final (icon, label, color, run, count) in actions)
              Tap(
                onTap: run,
                child: Padding(
                  padding: pa(4),
                  child: vs([
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        iconBox(icon, size: 48, icon_: 22, r: 16, bg: color, c: Colors.white),
                        if (count > 0) Positioned(right: -4, top: -4, child: CountDot(count, ring: true)),
                      ],
                    ),
                    T(label, s: 12, lh: 20.4, w: 500, max: 1, align: TextAlign.center),
                  ], gap: 6, x: CrossAxisAlignment.center),
                ),
              ),
          ], cols: 4, gap: 0, run: 12),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 16,
        p: pd(8, 12),
      ),
      if (_plan != null) _PlanCard(plan: _plan!, openPlan: openPlan, publicPath: isOpenPage(event) ? '/suchi/${scope.id}' : ''),
    ], gap: 12);
  }

  Widget _meter(String label, double v, double max, Color c, int percent) => vs([
        hs([
          T(label, s: 12, lh: 20.4, c: C.muted),
          T('${bn(percent)}%', s: 12, lh: 20.4, w: 700),
          ex(T('${taka(v)} / ${taka(max)}', s: 12, lh: 20.4, c: C.muted, max: 1, align: TextAlign.right)),
        ], gap: 8),
        Bar(v, max, h: 6, c: c),
      ], gap: 6);
}

/// আজ (না থাকলে সামনের দিন) কী অনুষ্ঠান, কারা দায়িত্বে, কত কাজ বাকি
class _PlanCard extends StatefulWidget {
  const _PlanCard({required this.plan, required this.openPlan, required this.publicPath});

  final J plan;
  final OpenPlan openPlan;
  final String publicPath;

  @override
  State<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<_PlanCard> {
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan, openPlan = widget.openPlan;
    final live = [for (final r in maps(plan['items'])) if (!truthy(r['cancelled'])) r];
    final today = str(plan['today']);
    final can = mapOf(plan['can']);
    bool dated(J r) => r['type'] == 'program' || r['type'] == 'duty';
    final days = {for (final r in live) if (dated(r) && str(r['date']).compareTo(today) >= 0) str(r['date'])}.toList()..sort();
    final day = days.firstOrNull;
    String from(J r) => truthy(r['from']) ? str(r['from']) : '99';
    final rows = day == null ? <J>[] : ([for (final r in live) if (r['date'] == day && dated(r)) r]..sort((a, b) => from(a).compareTo(from(b))));
    final tasks = live.where((r) => r['type'] == 'task' && r['status'] != 'done').length;
    final out = live.where((r) => r['type'] == 'borrow' && r['status'] != 'returned').length;
    if (rows.isEmpty && tasks == 0 && out == 0 && widget.publicPath.isEmpty && !can.values.any(truthy)) return const SizedBox.shrink();
    const first = 4, max = 10;
    final now = dhaka(uiNow());
    final hm = day == today ? '${'${now.hour}'.padLeft(2, '0')}:${'${now.minute}'.padLeft(2, '0')}' : '';
    bool isLive(J r) => hm.isNotEmpty && truthy(r['from']) && str(r['from']).compareTo(hm) <= 0 && (!truthy(r['to']) || str(r['to']).compareTo(hm) > 0);
    return box(
      vs([
        Padding(
          padding: po(l: 16, r: 16, t: 14, b: 10),
          child: hs([
            iconBox('calendar', bg: tw('fuchsia', 500, .1), c: tone('fuchsia', 600, 300)),
            ex(vs([
              T(day == null ? 'আয়োজন' : day == today ? 'আজকের আয়োজন' : 'সামনের আয়োজন', s: 15, lh: 18.75, w: 700, max: 1),
              T(day == null ? 'কর্মসূচি, দায়িত্ব ও প্রস্তুতি' : '${dateBn(day, Df.wdm)} · ${bn(rows.length)}টি কর্মসূচি ও দায়িত্ব', s: 12, lh: 20.4, c: C.muted, max: 1),
            ])),
            Tap(onTap: () => openPlan('today'), child: Padding(padding: pd(8, 4), child: T('সব দেখুন ›', s: 12, w: 600, c: C.brand))),
          ], gap: 10),
        ),
        if (rows.isNotEmpty) ...[
          box(
            divided([
              for (final r in rows.take(_more ? max : first))
                Tap(
                  onTap: () => openPlan(str(r['type'])),
                  child: box(
                    hs([
                      SizedBox(width: 71, child: T(_start(r), s: 11.5, lh: 14.4, w: 600, c: C.brand)),
                      ex(vs([
                        hs([if (isLive(r)) box(null, w: 6, h: 6, r: 6, bg: tw('emerald', 500)), fx(T(str(r['title']), s: 14, w: 500, max: 1))], gap: 6),
                        if (r['type'] == 'duty') T(joinParts([(r['people'] as List?)?.join(', '), r['group']]), s: 12, c: C.muted, max: 1),
                      ])),
                      r['type'] == 'duty'
                          ? badge('দায়িত্ব', s: 10.5, w: 400, p: pd(6, 2), bg: tint('purple'), c: tone('purple', 700, 300))
                          : badge('অনুষ্ঠান', s: 10.5, w: 400, p: pd(6, 2), bg: tint('pink'), c: tone('pink', 700, 300)),
                    ], gap: 12),
                    bg: isLive(r) ? tw('emerald', 500, .05) : null,
                    p: pd(16, 10),
                  ),
                ),
            ]),
            border: topLine(),
          ),
          if (rows.length > first)
            box(
              wr([
                if (_more && rows.length > max) Tap(onTap: () => openPlan('today'), child: T('বাকি ${bn(rows.length - max)}টিসহ সবগুলো আয়োজনে দেখুন ›', s: 12, w: 600, c: C.brand)),
                Tap(
                  onTap: () => setState(() => _more = !_more),
                  child: pill(_more ? 'কম দেখান ▴' : 'আরও ${bn((rows.length > max ? max : rows.length) - first)}টি দেখুন ▾', bg: C.lineA(.45), c: C.muted, p: pd(12, 4)),
                ),
              ], gap: 8, m: WrapAlignment.center),
              border: topLine(),
              p: pd(16, 8),
            ),
        ] else
          box(
            hs([
              Dashed(r: 12, child: SizedBox.square(dimension: 40, child: Center(child: Ic('clock', size: 18, c: C.muted)))),
              ex(T('সামনের কোনো কর্মসূচি বা দায়িত্ব এখনো লেখা হয়নি।', s: 14, c: C.muted)),
              if (truthy(can['program']) || truthy(can['duty']))
                Tap(onTap: () => openPlan(truthy(can['program']) ? 'program' : 'duty', true), child: pill('+ কর্মসূচি যোগ', bg: C.brandA(.1), c: C.brand, p: pd(12, 6))),
            ], gap: 12),
            border: topLine(),
            p: pa(16),
          ),
        if (tasks > 0 || out > 0)
          box(
            wr([
              if (tasks > 0) Tap(onTap: () => openPlan('task'), child: pill('${bn(tasks)}টি কাজ বাকি', bg: tint('amber'), c: dl(tw('amber', 800), tw('amber', 200)), p: pd(10, 4))),
              if (out > 0) Tap(onTap: () => openPlan('borrow'), child: pill('${bn(out)}টি ধার ফেরত বাকি', bg: dl(tw('slate', 100), tw('slate', 500, .15)), c: dl(tw('slate', 700), tw('slate', 300)), p: pd(10, 4))),
            ], gap: 8),
            border: topLine(),
            p: pd(16, 10),
          ),
        box(
          grid([
            Btn.soft('কর্মকাণ্ড সাজান', onTap: () => openPlan('today'), icon: 'calendar', iconSize: 16, p: pd(8, 10)),
            if (widget.publicPath.isNotEmpty)
              Btn('কর্মসূচির পাতা', onTap: () => openLink(context, widget.publicPath), icon: 'share', iconSize: 16, s: 14, p: pd(8, 10))
            else
              box(Center(child: T('খোলা পাতা বন্ধ (দেখার অনুমতি “সবাই” নয়)', s: 11.5, c: C.muted, align: TextAlign.center)), bg: C.lineA(.35), r: 12, p: pd(8)),
          ]),
          border: topLine(),
          p: pa(12),
        ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      clip: true,
    );
  }

  String _start(J r) {
    final t = timeRange(r).split(' – ').first;
    return t.isEmpty ? 'সারাদিন' : t;
  }
}

const _srcHue = {'chada': ('sky', 500), 'guest': ('violet', 500), 'pronami': ('amber', 500), 'sponsor': ('emerald', 500), 'transfer': ('slate', 500), 'other': ('rose', 400)};
Color _srcColor(Object? key) {
  final (hue, shade) = _srcHue[key] ?? ('slate', 400);
  return tw(hue, shade);
}

/* ---------------- ড্যাশবোর্ড (sliver) ---------------- */
class Dashboard extends StatefulWidget {
  const Dashboard({super.key, required this.scope, required this.onOpen});

  final FundScope scope;
  final ValueChanged<J> onOpen;

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  bool _allCats = false;

  Widget _link(String text, String tab) => Tap(onTap: () => widget.scope.go(tab), child: T(text, s: 12, w: 600, c: C.brand));

  Widget _kpi(String label, String value, String sub, {Color? c, String? tab}) {
    final body = box(vs([T(label, s: 11, w: 500, c: C.muted, max: 1), T(value, s: 18, w: 700, c: c, max: 1), T(sub, s: 11, c: C.muted, max: 1)]), bg: C.surface, bd: C.line, r: 12, p: pd(14, 12));
    return tab == null ? body : Tap(onTap: () => widget.scope.go(tab), child: body);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.scope.data, t = widget.scope.totals;
    double n(String k) => numOf(t[k]);
    final items = maps(data['items'])..sort((a, b) {
        final c = numOf(b['spent']).compareTo(numOf(a['spent']));
        return c != 0 ? c : numOf(b['budget']).compareTo(numOf(a['budget']));
      });
    final topItems = items.take(8).toList();
    final adv = [for (final a in maps(data['advances'])) if (numOf(a['left']) != 0) a];
    final cats = [for (final c in maps(data['byCategory'])) Slice(str(c['label']), numOf(c['amount']))];
    final srcs = topN([for (final c in maps(data['bySource'])) Slice(str(c['label']), numOf(c['amount']))], 5);
    final holders = [for (final h in maps(data['holders'])) if (numOf(h['balance']) != 0) h];
    final shops = maps(data['shops']).where((x) => numOf(x['due']) > 0).length;
    final expense = n('expense'), budget = n('budget'), pledged = n('pledged');
    final net = numOf(t['net'] ?? t['cash']);
    final over = budget > 0 && expense > budget;
    final recent = maps(data['recent']);
    final cards = <Widget>[
      grid([
        _kpi('বাজেটের কত খরচ', budget > 0 ? '${bn((expense / budget * 100).round())}%' : '—', budget > 0 ? 'বাজেট ${taka(budget)}' : 'ফর্দে বাজেট নেই', c: over ? tw('rose', 600) : null),
        _kpi('সবচেয়ে বেশি খরচ', cats.firstOrNull?.label ?? '—', cats.isEmpty ? 'এখনো খরচ নেই' : '${taka(cats.first.value)} · ${bn(pct(cats.first.value, expense).round())}%'),
        _kpi('দোকানে বাকি', taka(n('shopDue')), shops > 0 ? '${bn(shops)}টি দোকানে' : 'কোথাও বাকি নেই', c: n('shopDue') > 0 ? tone('orange', 700, 300) : null, tab: 'cash'),
        _kpi('সব দেনা মিটিয়ে থাকবে', taka(net), n('payable') > 0 ? 'দেনা ${taka(n('payable'))}' : 'কোনো দেনা নেই', c: net < 0 ? tw('rose', 600) : tone('emerald'), tab: 'cash'),
      ]),
      CardBox(
        title: 'কোন খাতে কত খরচ',
        action: T('মোট ${taka(expense)}', s: 12, c: C.muted),
        child: cats.isEmpty
            ? const Empty('এখনো কোনো খরচ নেই।')
            : vs([
                Donut(topN(cats), center: 'মোট ব্যয়'),
                box(
                  vs([
                    Padding(padding: po(b: 12), child: T('খাত ধরে, বেশি থেকে কম', s: 12, w: 600, c: C.muted)),
                    RankBars(_allCats ? cats : cats.take(6).toList(), total: expense),
                    if (cats.length > 6)
                      Padding(
                        padding: po(t: 12),
                        child: Tap(onTap: () => setState(() => _allCats = !_allCats), child: T(_allCats ? 'কম দেখান' : 'সব ${bn(cats.length)}টি খাত দেখুন', s: 14, w: 600, c: C.brand)),
                      ),
                  ]),
                  mg: po(t: 20),
                  p: po(t: 16),
                  border: topLine(),
                ),
              ]),
      ),
      CardBox(title: 'আয়ের উৎস', child: srcs.isEmpty ? const Empty('এখনো কোনো আয় নেই।') : Donut(srcs, center: 'মোট আয়', size: 150)),
      CardBox(
        title: 'ধার্য চাঁদা আদায়',
        action: _link('তালিকা →', 'pledges'),
        child: pledged > 0
            ? vs([
                hs([ex(T(taka(n('pledgePaid')), s: 20, w: 700)), T('/ ${taka(pledged)}', s: 14, c: C.muted)], x: base),
                Bar(n('pledgePaid'), pledged, c: tw('sky', 500)),
                TR([sp('আদায় ${bn(pct(n('pledgePaid'), pledged).round())}% · বাকি '), b(taka(n('pledgeDue')), c: tw('rose', 600))], s: 14, c: C.muted),
              ], gap: 8)
            : const Empty('কারো চাঁদা এখনো ধার্য করা হয়নি।'),
      ),
      if (maps(data['incomeBy']).isNotEmpty) _IncomeBy(groups: maps(data['incomeBy']), total: n('income')),
      CardBox(title: 'দিনে দিনে আয় ও ব্যয়', child: maps(data['daily']).isEmpty ? const Empty('এখনো কোনো লেনদেন নেই।') : TrendChart(daily: maps(data['daily']), opening: n('opening'))),
      CardBox(title: 'কার হাতে কত টাকা', action: _link('বিস্তারিত →', 'cash'), child: holders.isEmpty ? const Empty('এখনো কারো হাতে টাকা নেই।') : HolderBars(holders.take(8).toList())),
      CardBox(
        title: 'বাজেট বনাম খরচ',
        child: vs([
          hs([
            ex(vs([T(taka(expense), s: 30, w: 700), T('ফর্দের মোট বাজেট ${taka(budget)}${n('unbudgeted') != 0 ? ' · ফর্দের বাইরে খরচ ${taka(n('unbudgeted'))}' : ''}', s: 14, c: C.muted)])),
            if (budget > 0) T('${bn((expense / budget * 100).round())}%', s: 18, w: 700, c: over ? tw('rose', 600) : tw('emerald', 600)),
          ], gap: 12, x: CrossAxisAlignment.end),
          gapH(12),
          Bar(expense, budget, over: over),
          gapH(16),
          if (topItems.isEmpty) const Empty('ফর্দে এখনো কোনো খাত নেই।'),
          vs([
            for (final i in topItems)
              vs([
                hs([
                  ex(TR([sp(str(i['name'])), if (numOf(i['payments']) > 1) sp('  (${bn(i['payments'])} বার)', s: 12, w: 400, c: C.muted)], s: 14, w: 500, max: 1)),
                  T(taka(i['spent']), s: 14, w: truthy(i['over']) ? 600 : 400, c: truthy(i['over']) ? tw('rose', 600) : null),
                  if (numOf(i['budget']) > 0) SizedBox(width: 96, child: T('/ ${taka(i['budget'])}', s: 12, c: C.muted, align: TextAlign.right)),
                ], gap: 8, x: base),
                Bar(numOf(i['spent']), numOf(i['budget']), over: truthy(i['over'])),
              ], gap: 4),
          ], gap: 12),
          if (items.length > topItems.length)
            Padding(padding: po(t: 12), child: Tap(onTap: () => widget.scope.go('items'), child: T('সব খাত দেখুন →', s: 14, w: 600, c: C.brand))),
        ]),
      ),
      _summary(n),
      if (adv.isNotEmpty)
        CardBox(
          title: 'অগ্রিমের হিসাব',
          child: divided([
            for (final a in adv)
              Padding(
                padding: pd(4, 8),
                child: vs([
                  hs([
                    ex(T(str(a['party']), s: 14, w: 700, max: 1)),
                    T(numOf(a['left']) < 0 ? 'তহবিল দেবে ${taka(-numOf(a['left']))}' : 'বাকি ${taka(a['left'])}', s: 14, w: 600, c: numOf(a['left']) < 0 ? tw('rose', 600) : tone('amber')),
                  ], gap: 8, x: base),
                  hs([
                    SizedBox(width: 64, child: Bar(numOf(a['spent']) + numOf(a['refund']), numOf(a['amount']), over: numOf(a['left']) < 0, c: tw('amber', 500))),
                    ex(T('${dateBn(a['date'])} · অগ্রিম ${taka(a['amount'])} · খরচ ${taka(a['spent'])}${truthy(a['refund']) ? ' · ফেরত ${taka(a['refund'])}' : ''}', s: 11.5, c: C.muted, max: 1)),
                  ], gap: 8),
                ], gap: 4),
              ),
          ]),
        ),
      CardBox(
        title: 'সাম্প্রতিক লেনদেন',
        action: _link('সব →', 'entries'),
        child: recent.isEmpty ? const Empty('এখনো কোনো লেনদেন নেই।') : vs(entrySections(recent.take(10).toList(), onOpen: widget.onOpen), gap: 12),
      ),
    ];
    return SliverList.separated(itemCount: cards.length, itemBuilder: (_, i) => cards[i], separatorBuilder: (_, __) => gapH(16));
  }

  Widget _summary(double Function(String) n) {
    final rows = <(String, double, Color?)>[
      ('শুরুর জমা', n('opening'), null),
      ('মোট আয়', n('income'), tone('emerald')),
      ('অগ্রিম ফেরত', n('refund'), null),
      ('সরাসরি ব্যয়', -(n('cashOut') - n('advanceGiven') - n('out') - n('settled')), null),
      ('দোকানের বাকি শোধ', -n('settled'), null),
      ('অগ্রিম দেওয়া', -n('advanceGiven'), null),
      ('অন্যত্র পাঠানো', -n('out'), null),
    ];
    return CardBox(
      title: 'হিসাবের সারসংক্ষেপ',
      child: vs([
        for (final (i, (l, v, c)) in rows.indexed)
          if (i < 2 || v != 0) hs([ex(T(l, s: 14, c: C.muted)), T('${v < 0 ? '−' : ''}${taka(v.abs())}', s: 14, c: c ?? (v < 0 ? tone('rose') : null))]),
        box(hs([const Expanded(child: T('তহবিলে আছে', s: 14, w: 700)), T(taka(n('cash')), s: 14, w: 700, c: n('cash') < 0 ? tw('rose', 600) : null)]), border: topLine(), p: po(t: 8)),
        if (n('shopDue') > 0) T('দোকানে বাকি ${taka(n('shopDue'))} (খরচে ধরা আছে, নগদ এখনো দেওয়া হয়নি)।', s: 12, c: tone('orange', 700, 300)),
        if (n('advanceOpen') > 0) T('এছাড়া অগ্রিম হিসেবে ${taka(n('advanceOpen'))} এখনো বিভিন্ন জনের হাতে আছে।', s: 12, c: C.muted),
        if (n('advanceOwed') > 0) T('অগ্রিমের চেয়ে বেশি খরচ করায় তহবিল থেকে ${taka(n('advanceOwed'))} ফেরত দিতে হবে।', s: 12, c: tw('rose', 600)),
      ], gap: 8),
    );
  }
}

/// কে কত দিলেন: উৎস ধরে নাম ও টাকা
class _IncomeBy extends StatefulWidget {
  const _IncomeBy({required this.groups, required this.total});

  final List<J> groups;
  final double total;

  @override
  State<_IncomeBy> createState() => _IncomeByState();
}

class _IncomeByState extends State<_IncomeBy> {
  String _src = 'all';
  bool _more = false;

  @override
  Widget build(BuildContext context) {
    final groups = widget.groups;
    final cur = groups.where((g) => g['key'] == _src).firstOrNull;
    final rows = [
      for (final g in cur == null ? groups : [cur])
        for (final p in maps(g['people'])) {...p, 'key': g['key'], 'src': g['label']},
    ]..sort((a, b) => numOf(b['amount']).compareTo(numOf(a['amount'])));
    const first = 8;
    Widget tab(String k, String label, Object? amount, int count) {
      final on = _src == k, c = on ? Colors.white : C.ink;
      return Tap(
        onTap: () => setState(() {
          _src = k;
          _more = false;
        }),
        child: box(
          hs([
            if (k != 'all') box(null, w: 8, h: 8, r: 8, bg: _srcColor(k)),
            T(label, s: 13, w: 600, c: c),
            T(taka(amount), s: 13, w: 600, c: c.withValues(alpha: .75)),
            T('· ${bn(count)}', s: 11, w: 600, c: c.withValues(alpha: .6)),
          ], gap: 6, min: true),
          r: 99,
          p: pd(12, 6),
          bd: on ? C.solid : C.line,
          bg: on ? C.solid : C.surface,
        ),
      );
    }

    return CardBox(
      title: 'কে কত দিলেন',
      action: T('মোট আয় ${taka(widget.total)}', s: 12, c: C.muted),
      child: vs([
        hScroll([
          tab('all', 'সব', widget.total, groups.fold(0, (a, g) => a + maps(g['people']).length)),
          for (final g in groups) tab(str(g['key']), str(g['label']), g['amount'], maps(g['people']).length),
        ]),
        gapH(12),
        divided([
          for (final (i, p) in (_more ? rows : rows.take(first)).indexed)
            Padding(
              padding: pd(0, 10),
              child: hs([
                SizedBox(width: 24, child: T(bn(i + 1), s: 12, c: C.muted, align: TextAlign.right)),
                ex(vs([
                  T(str(p['name']), s: 14.5, w: 500, max: 1),
                  hs([
                    box(null, w: 6, h: 6, r: 6, bg: _srcColor(p['key'])),
                    ex(T('${p['src']}${truthy(p['note']) ? ' — ${p['note']}' : ''}${numOf(p['count']) > 1 ? ' · ${bn(p['count'])} বারে' : ''}${truthy(p['last']) ? ' · ${dateBn(p['last'])}' : ''}', s: 11.5, c: C.muted, max: 1)),
                  ], gap: 6),
                ])),
                T(taka(p['amount']), w: 700, c: tone('emerald')),
              ], gap: 12),
            ),
        ]),
        if (rows.length > first)
          Padding(padding: po(t: 12), child: Tap(onTap: () => setState(() => _more = !_more), child: T(_more ? 'কম দেখান ▴' : 'আরও ${bn(rows.length - first)} জন দেখুন ▾', s: 14, w: 600, c: C.brand))),
      ]),
    );
  }
}
