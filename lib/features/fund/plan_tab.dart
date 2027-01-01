import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/history.dart';
import 'package:rbc_flutter_professional/features/fund/plan_common.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:share_plus/share_plus.dart';

export 'package:rbc_flutter_professional/features/fund/plan_common.dart';

/// ড্যাশবোর্ডের শর্টকাট থেকে এলে: কোন অংশ খুলবে, সরাসরি "যোগ" শিট কি না
class PlanStart {
  const PlanStart(this.section, {this.add = false});

  final String section;
  final bool add;
}

/// কোন ঘর কোন ধরনে লাগে
const _fields = {
  'program': ['title', 'date', 'time', 'place', 'note', 'visibility'],
  'duty': ['title', 'people', 'group', 'date', 'time', 'place', 'status', 'note', 'visibility'],
  'task': ['title', 'people', 'date', 'status', 'note', 'visibility'],
  'gift': ['title', 'qty', 'person', 'phone', 'date', 'via', 'note', 'visibility'],
  'seva': ['title', 'person', 'phone', 'date', 'time', 'headcount', 'status', 'note', 'visibility'],
  'mandap': ['title', 'amount', 'qty', 'person', 'phone', 'purpose', 'via', 'date', 'note', 'visibility'],
  'borrow': ['title', 'qty', 'person', 'phone', 'date', 'returnedQty', 'note', 'visibility'],
};
const _titleLabel = {'program': 'কী পূজা/অনুষ্ঠান', 'duty': 'কোন দায়িত্ব', 'task': 'কী কাজ', 'gift': 'কী দান করলেন', 'seva': 'কোন সেবা', 'mandap': 'কী দিলেন (জিনিস বা টাকা)', 'borrow': 'কী জিনিস'};
const _personLabel = {'gift': 'দাতার নাম', 'seva': 'কে করছেন (পরিবার/ব্যক্তি)', 'mandap': 'দাতার নাম', 'borrow': 'কার বাড়ি থেকে'};

/// প্রতিটি লেখা আলাদা করে সবার জন্য খোলা, অথবা শুধু কমিটি ও টিমের। ফোন নম্বর কখনো খোলা পাতায় যায় না।
const _vis = {
  'public': ('সবার জন্য', 'globe', 'গ্রামবাসী ও বাইরের সবাই “কর্মসূচি” পাতায় দেখবেন'),
  'committee': ('শুধু কমিটি', 'lock', 'শুধু তহবিলের কমিটি ও টিম দেখবেন'),
};
String _visOf(J r) => truthy(r['shown']) ? 'public' : 'committee';
(Color, Color) _visTone(String k) => k == 'public' ? (tint('emerald'), tone('emerald', 700, 300)) : (dl(tw('slate', 100), tw('slate', 500, .15)), dl(tw('slate', 600), tw('slate', 300)));

Widget _visBadge(J r) {
  final k = _visOf(r);
  final (bg, c) = _visTone(k);
  return box(hs([Ic(_vis[k]!.$2, size: 11, c: c), T(_vis[k]!.$1, s: 10.5, lh: 17, w: 600, c: c)], gap: 4, min: true), bg: bg, r: 6, p: pd(6, 2));
}

/*
 * আয়োজন: টাকার হিসাবের বাইরে পূজার সব কাজ (কর্মসূচি, দায়িত্ব, কাজ, দান, সেবা, মণ্ডপে দান, ধার)।
 * কে কী লিখতে পারবেন তা সার্ভার বলে দেয় (can); যাঁর যে কাজ নেই, তাঁর কাছে "যোগ" বোতামও আসে না।
 */
class PlanTab extends StatefulWidget {
  const PlanTab({super.key, required this.scope, this.start});

  final FundScope scope;
  final PlanStart? start;

  @override
  State<PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends State<PlanTab> {
  J? _plan;
  late String _sec = widget.start?.section ?? 'today';
  (String, J?)? _sheet;
  J? _view;
  bool _showCancelled = false;

  @override
  void initState() {
    super.initState();
    if (widget.start?.add ?? false) _sheet = (_sec, null);
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await FundApi.plan(widget.scope.id);
      if (mounted) setState(() => _plan = p);
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _plan ??= {});
    }
  }

  Future<void> _quick(J r, J body, String ok) async {
    try {
      await FundApi.editPlan(widget.scope.id, idOf(r), body);
      notifySuccess(ok);
      _load();
    } catch (e) {
      notifyError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan, scope = widget.scope;
    if (plan == null) return SliverToBoxAdapter(child: vs([for (var i = 0; i < 3; i++) const Skel(h: 80)], gap: 8));
    final can = mapOf(plan['can']), today = truthy(plan['today']) ? str(plan['today']) : todayIso();
    final all = maps(plan['items']), live = [for (final r in all) if (!truthy(r['cancelled'])) r];
    final email = (context.read<AuthController>().user?.email ?? '').toLowerCase();
    bool mine(J r) => scope.manager || (email.isNotEmpty && str(mapOf(r['createdBy'])['email']).toLowerCase() == email);
    final add = planSections.firstWhere((s) => s.$1 == _sec).$4, canAdd = truthy(can[_sec]);
    final view = _view == null ? null : all.where((r) => idOf(r) == idOf(_view!)).firstOrNull ?? _view!;

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: po(b: 12),
          child: vs([
            PlanCountdown(event: scope.event, items: live, today: today),
            if (scope.member) _publicBar(numOf(plan['publicCount']).toInt(), live.length),
          ], gap: 12),
        ),
      ),
      PinnedHeaderSliver(
        child: box(
          hScroll([
            for (final (key, label, icon, _) in planSections)
              () {
                final on = _sec == key, n = key == 'today' ? 0 : live.where((r) => r['type'] == key).length, c = on ? Colors.white : C.ink;
                return Tap(
                  onTap: () => setState(() => _sec = key),
                  child: box(
                    hs([Ic(icon, size: 15, c: c), T(label, s: 13, w: 600, c: c), if (n > 0) T(bn(n), s: 11, w: 600, c: on ? Colors.white70 : C.muted)], gap: 6, min: true),
                    bg: on ? C.solid : C.surface,
                    bd: on ? C.solid : C.line,
                    r: 99,
                    p: pd(14, 8),
                  ),
                );
              }(),
          ]),
          bg: C.surface2,
          p: pd(0, 4),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: po(t: 12),
          child: vs([
            if (_sec == 'today')
              _today(live, today)
            else ...[
              ..._summary(_sec, [for (final r in live) if (r['type'] == _sec) r]),
              hs([
                ex(all.any((r) => r['type'] == _sec && truthy(r['cancelled']))
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Tap(onTap: () => setState(() => _showCancelled = !_showCancelled), child: T(_showCancelled ? 'বাতিলগুলো লুকান' : 'বাতিলগুলোও দেখুন', s: 12, c: C.muted, deco: TextDecoration.underline)),
                      )
                    : const SizedBox()),
                if (canAdd) Btn(add, icon: 'plus', iconSize: 16, s: 14, p: pd(20, 9), onTap: () => setState(() => _sheet = (_sec, null))),
              ], gap: 8),
              _list([for (final r in _showCancelled ? all : live) if (r['type'] == _sec) r], canAdd ? 'এখনো কিছু লেখা হয়নি। “$add” চাপুন।' : 'এখনো কিছু লেখা হয়নি।'),
            ],
            if (view != null)
              _Detail(
                row: view,
                canEdit: truthy(can[view['type']]) && mine(view),
                onClose: () => setState(() => _view = null),
                onEdit: () => setState(() {
                  _sheet = (str(view['type']), view);
                  _view = null;
                }),
                onQuick: (body, ok) => _quick(view, body, ok),
              ),
            if (_sheet != null) _PlanSheet(scope: scope, type: _sheet!.$1, row: _sheet!.$2, onClose: () => setState(() => _sheet = null), onSaved: _load),
          ], gap: 12),
        ),
      ),
    ]);
  }

  Widget _publicBar(int count, int total) {
    final id = widget.scope.id;
    return box(
      hs([
        iconBox(count > 0 ? 'globe' : 'lock', r: 8, bg: count > 0 ? tw('emerald', 500) : C.lineA(.6), c: count > 0 ? Colors.white : C.muted),
        ex(vs([
          T(count > 0 ? '${bn(count)}টি লেখা সবার জন্য খোলা' : 'সব লেখা শুধু কমিটির জন্য', s: 14, w: 700),
          T(count > 0 ? (total > count ? 'বাকি ${bn(total - count)}টি শুধু কমিটি দেখছেন' : 'কমিটির জন্য আলাদা কিছু নেই') : 'যেটি সবাইকে দেখাতে চান, সেটি খুলে “সবার জন্য” বেছে দিন', s: 12, c: C.muted),
        ])),
        if (count > 0) ...[
          Btn.soft('দেখুন', r: 8, p: pd(12, 6), onTap: () => openLink(context, '/suchi/$id')),
          Btn('শেয়ার', icon: 'share', iconSize: 14, s: 14, r: 8, p: pd(12, 6), onTap: () => Share.share('${widget.scope.event['title']} · কর্মসূচি\n${AppConfig.websiteUrl}/suchi/$id')),
        ],
      ], gap: 12),
      bg: C.surface,
      bd: C.line,
      r: 12,
      p: pd(14, 10),
    );
  }

  /// আজ: আজকের কর্মসূচি, কারা দায়িত্বে, কোন সেবা, কোন কাজ বাকি
  Widget _today(List<J> items, String today) {
    List<J> at(String t) => [for (final r in items) if (r['type'] == t && r['date'] == today) r];
    final open = [for (final r in items) if (r['type'] == 'task' && r['status'] != 'done' && (!truthy(r['date']) || str(r['date']).compareTo(today) <= 0)) r];
    final out = items.where((r) => r['type'] == 'borrow' && r['status'] != 'returned').length;
    return vs([
      T(dateBn(today, Df.wdm), s: 14, w: 600),
      for (final (title, rows, empty) in [
        ('আজকের কর্মসূচি', at('program'), 'আজ কোনো কর্মসূচি লেখা নেই।'),
        ('আজ কারা দায়িত্বে', at('duty'), 'আজকের দায়িত্ব এখনো ঠিক করা হয়নি।'),
        ('আজকের সেবা ও আপ্যায়ন', at('seva'), ''),
        ('বাকি কাজ', open, ''),
      ])
        if (rows.isNotEmpty || empty.isNotEmpty)
          vs([
            T('$title${rows.isEmpty ? '' : ' · ${bn(rows.length)}'}', s: 13, w: 700, c: C.muted),
            rows.isEmpty ? Empty(empty) : _rows(rows),
          ], gap: 6),
      if (out > 0)
        box(TR([b('${bn(out)}টি ধার আনা জিনিস'), sp(' এখনো ফেরত দেওয়া বাকি।')], s: 14, c: tone('amber', 900, 200)), bg: tint('amber'), r: 12, p: pd(14, 10)),
    ], gap: 16);
  }

  /// তারিখ অনুযায়ী ভাগ করা তালিকা; তারিখ ছাড়াগুলো শেষে
  Widget _list(List<J> rows, String empty) {
    if (rows.isEmpty) return Empty(empty);
    final days = <String, List<J>>{};
    for (final r in rows) {
      (days[str(r['date'])] ??= []).add(r);
    }
    final keys = days.keys.toList()..sort((a, b) => a.isEmpty ? 1 : b.isEmpty ? -1 : a.compareTo(b));
    return vs([
      for (final k in keys)
        vs([Padding(padding: pd(4), child: T(k.isEmpty ? 'তারিখ ছাড়া' : dateBn(k, Df.wsdm), s: 12.5, w: 700, c: C.muted)), _rows(days[k]!)], gap: 6),
    ], gap: 12);
  }

  Widget _rows(List<J> rows) {
    final rest = [for (final r in rows) if (r['type'] != 'duty') r];
    return vs([
      for (final r in rows)
        if (r['type'] == 'duty') _duty(r),
      if (rest.isNotEmpty) box(divided([for (final r in rest) _row(r)]), bg: C.surface, bd: C.line, r: 12, clip: true),
    ], gap: 8);
  }

  Widget _duty(J r) {
    final off = truthy(r['cancelled']), from = dayTime(r['from']), to = dayTime(r['to']), c = tone('purple', 700, 300);
    return Opacity(
      opacity: off ? .5 : 1,
      child: Tap(
        onTap: () => setState(() => _view = r),
        child: box(
          IntrinsicHeight(
            child: hs([
              box(
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Ic('shield', c: c),
                    gapH(4),
                    T(from.isEmpty ? 'সারাদিন' : from, s: 11, lh: 13.75, w: 600, c: c, align: TextAlign.center),
                    if (to.isNotEmpty) T('– $to', s: 10, lh: 12.5, c: c.withValues(alpha: .8), align: TextAlign.center),
                  ],
                ),
                w: 64,
                bg: tint('purple'),
                r: 8,
                p: pd(2, 8),
              ),
              ex(vs([
                hs([ex(T(str(r['title']), s: 15, lh: 20.6, w: 600, deco: off ? TextDecoration.lineThrough : null)), statusBadge(r)], gap: 8, x: top),
                gapH(6),
                peopleChips(peopleOf(r)),
                gapH(6),
                wr([
                  if (truthy(r['group'])) box(T('দল: ${r['group']}', s: 11.5, c: C.muted), bd: C.line, r: 6, p: pd(6, 1)),
                  if (truthy(r['place'])) T('📍 ${r['place']}', s: 11.5, c: C.muted),
                  if (from.isEmpty && to.isEmpty && !truthy(r['date'])) T('তারিখ দেওয়া নেই', s: 11.5, c: C.muted),
                  _visBadge(r),
                ], gap: 6),
              ])),
            ], gap: 12, x: CrossAxisAlignment.stretch),
          ),
          bg: C.surface,
          bd: C.line,
          r: 12,
          p: pa(12),
        ),
      ),
    );
  }

  Widget _row(J r) {
    final off = truthy(r['cancelled']), type = r['type'], qty = planQty(r['qty'], r['unit']);
    final sub = joinParts(switch (type) {
      'program' => [timeRange(r), r['place']],
      'task' => [peopleOf(r).join(', ')],
      'gift' => [r['person'], qty, if (truthy(r['via'])) 'মাধ্যম: ${r['via']}'],
      'seva' => [r['person'], dayTime(r['from']), if (truthy(r['headcount'])) '${bn(r['headcount'])} জন'],
      'mandap' => [r['person'], if (truthy(r['amount'])) taka(r['amount']), qty, r['purpose']],
      _ => [r['person'], qty, if (truthy(r['qty'])) 'ফেরত ${bn(r['returnedQty'])}'],
    });
    final from = dayTime(r['from']);
    return Opacity(
      opacity: off ? .5 : 1,
      child: Tap(
        onTap: () => setState(() => _view = r),
        child: Padding(
          padding: pd(14, 12),
          child: hs([
            if (type == 'program') SizedBox(width: 56, child: T(from.isEmpty ? '—' : from, s: 11.5, lh: 14.4, w: 600, c: C.brand, align: TextAlign.center)),
            ex(vs([
              T(str(r['title']), s: 15, w: 500, max: 1, deco: off ? TextDecoration.lineThrough : null),
              gapH(2),
              hs([_visBadge(r), if (sub.isNotEmpty) ex(T(sub, s: 12, c: C.muted, max: 1))], gap: 6),
            ])),
            if (off || !const {'program', 'gift', 'mandap'}.contains(type)) statusBadge(r),
            T('›', c: C.muted),
          ], gap: 12),
        ),
      ),
    );
  }

  /// দান, ধার, সেবা ও মণ্ডপে দানের যোগফল
  List<Widget> _summary(String type, List<J> rows) {
    if (rows.isEmpty) return const [];
    List<Widget> card(Widget child) => [box(child, bg: C.surface, bd: C.line, r: 12, p: pd(14, 12))];
    double sum(String k) => rows.fold(0.0, (a, r) => a + numOf(r[k]));
    int doneN() => rows.where((r) => r['status'] == 'done').length;
    switch (type) {
      case 'gift' || 'borrow':
        final people = {for (final r in rows) r['person']}.length;
        final by = <String, J>{};
        for (final r in rows) {
          final x = by['${r['title']}|${str(r['unit'])}'] ??= {'title': r['title'], 'unit': r['unit'], 'qty': 0.0, 'n': 0, 'back': 0.0};
          x['qty'] += numOf(r['qty']);
          x['back'] += numOf(r['returnedQty']);
          x['n']++;
        }
        final list = by.values.toList()..sort((a, b) => (b['n'] as int).compareTo(a['n'] as int));
        return card(vs([
          T(type == 'gift' ? 'মোট ${bn(people)} জন দাতা' : '${bn(people)}টি বাড়ি থেকে আনা', s: 12, w: 600, c: C.muted),
          gapH(8),
          wr([
            for (final x in list)
              box(
                TR([
                  b(str(x['title'])),
                  sp(' ${numOf(x['qty']) > 0 ? planQty(x['qty'], x['unit']) : '${bn(x['n'])} বার'}'),
                  if (type == 'borrow' && numOf(x['qty']) > 0) sp(' · ফেরত ${bn(x['back'])}', c: tw(numOf(x['back']) >= numOf(x['qty']) ? 'emerald' : 'amber', 600)),
                ], s: 13),
                bg: C.lineA(.4),
                r: 8,
                p: pd(10, 4),
              ),
          ], gap: 6),
        ]));
      case 'mandap':
        final cash = sum('amount');
        return card(vs([
          TR([sp('মোট '), b('${bn(rows.length)}টি দান'), if (cash > 0) ...[sp(' · নগদ '), b(taka(cash))]], s: 14),
          T('এটি তহবিলের হিসাবে যোগ হয় না; মণ্ডপ/ক্লাবের সম্পদ হিসেবে আলাদা থাকে।', s: 12, c: C.muted),
        ]));
      case 'seva':
        final n = sum('headcount');
        return card(TR([b('${bn(rows.length)}টি সেবা'), if (n > 0) ...[sp(' · মোট '), b('${bn(n)} জন'), sp(' খাওয়ানো')], sp(' · সম্পন্ন ${bn(doneN())}')], s: 14));
      case 'duty':
        Widget cell(String l, int v) => Padding(padding: pd(8, 10), child: vs([T(bn(v), s: 18, w: 700, align: TextAlign.center), T(l, s: 11, c: C.muted, align: TextAlign.center)]));
        return [box(
          dividedX([cell('মোট দায়িত্ব', rows.length), cell('দায়িত্বে মানুষ', {for (final r in rows) ...peopleOf(r)}.length), cell('আজকের পালা', rows.where((r) => r['date'] == todayIso()).length)]),
          bg: C.surface,
          bd: C.line,
          r: 12,
        )];
      case 'task':
        return card(vs([
          hs([const Expanded(child: T('কাজ সম্পন্ন', s: 14)), T('${bn(doneN())} / ${bn(rows.length)}', s: 14, w: 700)]),
          gapH(8),
          Bar(doneN(), rows.length, h: 6, c: tw('emerald', 500), track: C.lineA(.6)),
        ]));
    }
    return const [];
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.row, required this.canEdit, required this.onClose, required this.onEdit, required this.onQuick});

  final J row;
  final bool canEdit;
  final VoidCallback onClose, onEdit;
  final void Function(J body, String ok) onQuick;

  @override
  Widget build(BuildContext context) {
    final r = row, type = r['type'], off = truthy(r['cancelled']), vis = _visOf(r), people = peopleOf(r);
    final (bg, c) = _visTone(vis);
    final lines = <(String, Object?)>[
      ('তারিখ', dateBn(r['date'], Df.wdm)),
      ('সময়', timeRange(r)),
      ('স্থান', r['place']),
      (_personLabel[type] ?? 'নাম', r['person']),
      ('ফোন', r['phone']),
      if (people.isNotEmpty) ('যাঁরা', peopleChips(people, big: true)),
      ('দল', r['group']),
      ('পরিমাণ', planQty(r['qty'], r['unit'])),
      if (truthy(r['amount'])) ('টাকা', taka(r['amount'])),
      if (truthy(r['headcount'])) ('কতজন', '${bn(r['headcount'])} জন'),
      if (type == 'borrow') ('ফেরত দেওয়া', planQty(r['returnedQty'] ?? 0, r['unit'])),
      ('উদ্দেশ্য', r['purpose']),
      ('কার মাধ্যমে', r['via']),
      ('নোট', r['note']),
      ('লিখেছেন', mapOf(r['createdBy'])['name']),
    ].where((x) => truthy(x.$2)).toList();
    final status = r['status'];
    final (J, String)? next = switch (type) {
      'task' => status == 'todo' ? ({'status': 'doing'}, 'কাজ শুরু হয়েছে') : status == 'doing' ? ({'status': 'done'}, 'কাজ সম্পন্ন') : null,
      'borrow' => status != 'returned' && truthy(r['qty']) ? ({'returnedQty': r['qty']}, 'সব ফেরত দেওয়া হয়েছে') : null,
      'duty' || 'seva' => status != 'done' ? ({'status': 'done'}, 'সম্পন্ন হয়েছে') : null,
      _ => null,
    };
    return Sheet(
      onClose: onClose,
      title: str(r['title']),
      footer: !canEdit || off
          ? null
          : hs([
              Btn.soft('বদলান', icon: 'edit', iconSize: 15, onTap: onEdit),
              if (next != null)
                ex(Btn('✓ ${next.$2}', full: true, onTap: () {
                  onQuick(next.$1, 'হালনাগাদ হয়েছে');
                  onClose();
                })),
            ], gap: 8),
      child: vs([
        box(
          hs([
            iconBox(_vis[vis]!.$2, size: 32, icon_: 16, r: 8, bg: bg, c: c),
            ex(vs([T(_vis[vis]!.$1, s: 14, w: 700), T(_vis[vis]!.$3, s: 12, c: C.muted)])),
            if (canEdit && !off)
              Btn.soft(vis == 'public' ? 'শুধু কমিটির করুন' : 'সবার জন্য খুলুন', s: 13, r: 8, p: pd(12, 6), onTap: () {
                final to = vis == 'public' ? 'committee' : 'public';
                onQuick({'visibility': to}, to == 'public' ? 'এখন সবার জন্য খোলা' : 'এখন শুধু কমিটি দেখবেন');
              }),
          ], gap: 12),
          bd: C.line,
          r: 12,
          p: pd(14, 10),
          mg: po(b: 12),
        ),
        if (off) Padding(padding: po(b: 12), child: note('এটি বাতিল করা হয়েছে (ইতিহাসে থেকে যায়)।', s: 14, lh: 20, bg: tint('rose'), c: tone('rose', 700, 300))),
        box(
          divided([
            for (final (k, v) in lines)
              Padding(padding: pd(14, 10), child: hs([SizedBox(width: 112, child: T(k, s: 14, c: C.muted)), ex(v is Widget ? v : T('$v', s: 14))], gap: 12, x: top)),
          ]),
          bd: C.line,
          r: 12,
        ),
        if (canEdit)
          Padding(
            padding: po(t: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Tap(
                onTap: () async {
                  if (!off && !await confirmAction(title: 'বাতিল করবেন?', text: 'মুছে যাবে না; “বাতিল” চিহ্নসহ ইতিহাসে থাকবে।', confirmText: 'বাতিল করুন')) return;
                  onQuick({'cancelled': !off}, off ? 'আবার চালু হয়েছে' : 'বাতিল করা হয়েছে');
                  onClose();
                },
                child: T(off ? 'আবার চালু করুন' : 'বাতিল করুন', s: 14, w: 600, c: off ? null : tw('rose', 600)),
              ),
            ),
          ),
        gapH(20),
        const T('ইতিহাস', s: 14, w: 700),
        gapH(8),
        History(r['history']),
      ]),
    );
  }
}

/// নতুন লেখা বা বদলানো: ধরন অনুযায়ী ঘর
class _PlanSheet extends StatefulWidget {
  const _PlanSheet({required this.scope, required this.type, required this.row, required this.onClose, required this.onSaved});

  final FundScope scope;
  final String type;
  final J? row;
  final VoidCallback onClose;
  final Future<void> Function() onSaved;

  @override
  State<_PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends State<_PlanSheet> {
  late final J f;
  bool _busy = false;

  String get type => widget.type;
  bool _has(String k) => _fields[type]!.contains(k);
  String _s(String k) => str(f[k]);

  @override
  void initState() {
    super.initState();
    final r = widget.row;
    f = {
      for (final k in ['title', 'person', 'phone', 'group', 'from', 'to', 'place', 'unit', 'purpose', 'via', 'note', 'status']) k: str(r?[k]),
      for (final k in ['qty', 'amount', 'headcount', 'returnedQty']) k: plain(r?[k]),
      'people': r == null ? '' : peopleOf(r).join(', '),
      'date': r == null ? todayIso() : str(r['date']),
      'visibility': r == null ? 'committee' : _visOf(r),
    };
    Catalog.instance
      ..addListener(_redraw)
      ..ensure();
  }

  @override
  void dispose() {
    Catalog.instance.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  List<Opt> get _titles {
    final ready = (str(widget.scope.event['title']).contains('পূজা') ? planSuggest : planGenericSuggest)[type];
    if (ready != null) return opts(ready);
    final first = type == 'borrow' ? const {'বাড়ি থেকে ধার আনা', 'ডেকোরেটরের মালামাল'} : const <String>{};
    final seen = <String>{};
    return [
      for (final lead in [true, false])
        for (final c in Catalog.instance.items)
          if (first.contains(c['group']) == lead && seen.add(str(c['name']))) Opt(str(c['name']), group: str(c['group']), data: c['unit']),
    ];
  }

  Future<void> _save() async {
    if (_s('title').trim().isEmpty) return notifyError('${_titleLabel[type]}, লিখুন');
    Object n(String k) => _s(k).trim().isEmpty ? '' : numOf(f[k]);
    final body = <String, Object?>{'type': type};
    for (final k in _fields[type]!) {
      switch (k) {
        case 'time':
          body.addAll({'from': f['from'], 'to': f['to']});
        case 'qty':
          body.addAll({'qty': n('qty'), 'unit': f['unit']});
        case 'amount' || 'headcount' || 'returnedQty':
          body[k] = n(k);
        case 'status':
          if (_s('status').isNotEmpty) body['status'] = f['status'];
        default:
          body[k] = f[k];
      }
    }
    setState(() => _busy = true);
    try {
      widget.row == null ? await FundApi.addPlan(widget.scope.id, body) : await FundApi.editPlan(widget.scope.id, idOf(widget.row!), body);
      notifySuccess('সংরক্ষিত');
      await widget.onSaved();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _set(String k, Object? v) => setState(() => f[k] = v);

  Widget _in(String k, String label, {String? hint, bool number = false, bool phone = false, int lines = 1}) =>
      field(label, Input(value: _s(k), hint: hint, number: number, phone: phone, allow: number ? moneyChars : null, lines: lines, onChanged: (v) => _set(k, v)));

  @override
  Widget build(BuildContext context) {
    final ev = widget.scope.event;
    final team = {for (final k in const ['managers', 'assistants', 'committee']) for (final p in maps(ev[k])) str(p['name'])}..remove('');
    final chosen = [for (final x in _s('people').split(',')) if (x.trim().isNotEmpty) x.trim()];
    final statuses = planStatuses(type), now = _s('status').isEmpty ? statuses.first.$1 : _s('status');
    return Sheet(
      onClose: widget.onClose,
      title: '${widget.row == null ? 'নতুন' : 'বদলান'}: ${planSections.firstWhere((s) => s.$1 == type).$2}',
      footer: Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : 'সংরক্ষণ', busy: _busy, full: true, p: pd(24, 12), onTap: _save),
      child: vs([
        field(
          _titleLabel[type]!,
          Combo(
            value: _s('title'),
            live: true,
            hint: 'তালিকা থেকে বাছুন বা নিজে লিখুন',
            options: _titles,
            onChange: (v, o) => setState(() {
              f['title'] = v;
              if (truthy(o?.data) && _s('unit').isEmpty && o!.data != lumpUnit) f['unit'] = '${o.data}';
            }),
          ),
        ),
        if (_has('person'))
          hs([
            ex(_in('person', _personLabel[type]!, hint: type == 'borrow' ? 'যেমন: বাদল দাসের বাড়ি' : 'নাম')),
            if (_has('phone')) SizedBox(width: 144, child: _in('phone', 'ফোন (ঐচ্ছিক)', hint: '০১৭…', phone: true)),
          ], gap: 8, x: CrossAxisAlignment.end),
        if (_has('people'))
          vs([
            _in('people', type == 'task' ? 'কে করবেন' : 'যাঁরা দায়িত্বে (কমা দিয়ে আলাদা)', hint: 'যেমন: রবি, শ্যামল, অমিত'),
            if (team.isNotEmpty)
              wr([
                for (final n in team.take(12))
                  () {
                    final on = chosen.contains(n);
                    return Tap(
                      onTap: () => _set('people', (on ? [for (final x in chosen) if (x != n) x] : [...chosen, n]).join(', ')),
                      child: box(T('${on ? '✓' : '+'} $n', s: 12, w: on ? 600 : 400), bd: on ? C.solid : C.line, bg: on ? C.brandA(.1) : null, r: 99, p: pd(10, 4)),
                    );
                  }(),
              ], gap: 6),
          ], gap: 6),
        if (_has('group')) _in('group', 'দল (ঐচ্ছিক)', hint: 'যেমন: যুব দল, মহিলা সমিতি'),
        if (_has('amount')) _in('amount', 'নগদ টাকা (থাকলে)', hint: '৳', number: true),
        if (_has('qty'))
          field(
            'পরিমাণ',
            hs([
              ex(Input(value: _s('qty'), number: true, allow: qtyChars, hint: 'যেমন: ২০', onChanged: (v) => _set('qty', v))),
              SizedBox(width: 104, child: Combo(value: _s('unit'), p: pd(8, 12), hint: 'একক', options: opts(unitOptions.where((u) => u != lumpUnit)), onChange: (v, _) => _set('unit', v))),
            ], gap: 6),
          ),
        if (_has('returnedQty') && widget.row != null) _in('returnedQty', 'ফেরত দেওয়া হয়েছে (মোট ${bn(f['qty'])} ${_s('unit')})', hint: '০', number: true),
        if (_has('headcount')) _in('headcount', 'কতজনকে খাওয়ানো/সেবা', hint: 'যেমন: ২৫', number: true),
        if (_has('date')) field(type == 'task' ? 'কবের মধ্যে' : 'তারিখ', DateInput(value: _s('date'), clear: true, onChanged: (v) => _set('date', v))),
        if (_has('time'))
          hs([
            ex(field('শুরু', TimeInput(value: _s('from'), onChanged: (v) => _set('from', v)))),
            ex(type == 'seva' ? const SizedBox() : field('শেষ', TimeInput(value: _s('to'), onChanged: (v) => _set('to', v)))),
          ], gap: 8),
        if (_has('place')) _in('place', 'স্থান (ঐচ্ছিক)', hint: 'যেমন: মূল মণ্ডপ'),
        if (_has('purpose')) _in('purpose', 'কোন উদ্দেশ্যে', hint: 'যেমন: মন্দির সংস্কার, ক্লাবের আসবাব'),
        if (_has('via')) _in('via', 'কার মাধ্যমে এলো', hint: 'নাম (ঐচ্ছিক)'),
        if (_has('status'))
          field(
            'অবস্থা',
            hs([
              for (final (k, l, _) in statuses)
                ex(Tap(
                  onTap: () => _set('status', k),
                  child: box(T(l, s: 14, w: 600, c: now == k ? null : C.muted, align: TextAlign.center), bd: now == k ? C.solid : C.line, bg: now == k ? C.brandA(.1) : null, r: 8, p: pd(8, 8)),
                )),
            ], gap: 6),
          ),
        if (_has('note')) _in('note', 'নোট (ঐচ্ছিক)', lines: 2),
        field(
          'কে দেখবেন',
          vs([
            grid([
              for (final MapEntry(key: k, value: v) in _vis.entries)
                () {
                  final on = f['visibility'] == k;
                  return Tap(
                    onTap: () => _set('visibility', k),
                    child: box(
                      vs([hs([Ic(v.$2, size: 15), T(v.$1, s: 14, w: 600)], gap: 6), gapH(2), T(v.$3, s: 11.5, lh: 15.8, c: C.muted)]),
                      bd: on ? C.solid : C.line,
                      bw: 2,
                      bg: on ? C.brandA(.06) : null,
                      r: 12,
                      p: pa(10),
                    ),
                  );
                }(),
            ]),
            if (f['visibility'] == 'public' && _has('phone')) T('ফোন নম্বর খোলা পাতায় কখনো দেখানো হয় না।', s: 11.5, c: C.muted),
          ], gap: 6),
        ),
      ], gap: 12),
    );
  }
}
