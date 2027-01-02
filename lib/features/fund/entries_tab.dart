import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/features/fund/admin_tools.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/questions.dart';
import 'package:rbc_flutter_professional/features/fund/history.dart';

String _or(List<Object?> options) => str(options.firstWhere(truthy, orElse: () => ''));

String entryTitle(J e) => switch (e['kind']) {
      'income' => _or([e['party'], e['sourceLabel'], fundSources[e['source']], 'আয়']),
      'refund' => '${str(e['party'])} অগ্রিম ফেরত',
      'return' => '${_or([e['category'], 'জিনিস'])} ফেরত',
      'advance' => '${e['party']} কে অগ্রিম',
      'handover' => '${e['holder']} → ${e['toHolder']}',
      'credit' => truthy(e['category']) ? '${e['category']} (বাকিতে)' : '${e['party']} থেকে বাকিতে',
      'settle' => '${e['party']}-এর বাকি শোধ',
      _ => _or([e['category'], e['party'], kinds[e['kind']]?.label]),
    };

String _qty(J e) => _or([qtyText(e['qtyNum'], e['qtyUnit']), e['qty']]);

String _sub(J e) {
  final kind = e['kind'];
  final income = {_or([fundSources[e['source']], 'আয়']), str(e['sourceLabel'])}.where((x) => x.isNotEmpty && x != entryTitle(e)).join(' — ');
  final method = fundMethods[e['method']];
  return joinParts([
    switch (kind) {
      'income' => income,
      'expense' => e['party'],
      'credit' => 'দোকান: ${e['party']}${truthy(e['via']) ? ' · এনেছেন ${e['via']}' : ''}',
      'settle' => 'দোকানের বাকি',
      'handover' => 'টাকা হস্তান্তর',
      _ => e['category'],
    },
    _qty(e),
    if (truthy(e['advanceId']) && kind == 'expense') 'অগ্রিম থেকে',
    if (truthy(e['holder']) && kind != 'handover')
      '${const {'income', 'refund', 'return'}.contains(kind) ? 'জমা' : kind == 'credit' ? 'দায়িত্বে' : 'দিয়েছেন'}: ${e['holder']}',
    if (method != 'নগদ') method,
  ]);
}

double _signed(J e) => e['status'] == 'rejected' || e['kind'] == 'handover' || e['kind'] == 'credit' ? 0 : (kinds[e['kind']]?.sign == '+' ? 1 : -1) * numOf(e['amount']);

/// দিন ধরে ভাগ করা লেনদেনের তালিকা; [selected] দিলে বাছাইয়ের ঘরসহ।
List<Widget> entrySections(List<J> items, {required ValueChanged<J> onOpen, Set<String>? selected, ValueChanged<String>? onToggle}) {
  final days = <(String, List<J>)>[];
  for (final e in items) {
    final d = str(e['date']);
    days.isNotEmpty && days.last.$1 == d ? days.last.$2.add(e) : days.add((d, [e]));
  }
  return [
    for (final (day, list) in days)
      () {
        final net = list.fold<double>(0, (a, e) => a + _signed(e));
        return box(
          vs([
            box(
              hs([
                ex(T(dateBn(day, Df.wdm), s: 13, w: 600)),
                T('${bn(list.length)}টি', s: 11.5, c: C.muted),
                if (net != 0) T('${net > 0 ? '+' : '−'}${taka(net.abs())}', s: 12.5, w: 600, c: tone(net > 0 ? 'emerald' : 'rose')),
              ], gap: 8, x: base),
              bg: C.lineA(.18),
              border: bottomLine(),
              p: pd(14, 8),
            ),
            divided([for (final e in list) _EntryRow(e, onOpen: () => onOpen(e), selected: selected?.contains(idOf(e)), onToggle: () => onToggle?.call(idOf(e)))], c: C.lineA(.8)),
          ]),
          bg: C.surface,
          bd: C.line,
          r: 12,
          clip: true,
        );
      }(),
  ];
}

class _EntryRow extends StatelessWidget {
  const _EntryRow(this.e, {required this.onOpen, required this.selected, required this.onToggle});

  final J e;
  final VoidCallback onOpen, onToggle;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final k = kinds[e['kind']] ?? kinds['expense']!;
    final edited = truthy(e['edited']) || maps(e['history']).any((h) => h['action'] == 'update');
    final sub = _sub(e), status = e['status'];
    final pending = status == 'pending';
    return Padding(
      padding: pd(14),
      child: hs([
        if (selected != null) Check(value: selected!, onChange: (_) => onToggle(), size: 20),
        ex(Tap(
          onTap: onOpen,
          child: Padding(
            padding: pd(0, 12),
            child: hs([
              iconBox(k.icon, size: 44, icon_: 19, bg: k.bg, c: k.tone),
              ex(vs([T(entryTitle(e), s: 15, lh: 20.6, w: 600, max: 1), T('${sub.isEmpty ? k.label : sub}${edited ? ' · সংশোধিত' : ''}', s: 12, c: C.muted, max: 1)])),
              vs([
                T('${k.sign}${taka(e['amount'])}', s: 15, w: 700, c: status == 'rejected' ? k.tone.withValues(alpha: .6) : k.tone, deco: status == 'rejected' ? TextDecoration.lineThrough : null),
                if (truthy(status) && status != 'approved')
                  badge(entryStatus[status] ?? '', s: 10.5, lh: 18, r: 4, p: pd(6), bg: pending ? dl(tw('amber', 100), tw('amber', 500, .15)) : dl(tw('rose', 100), tw('rose', 500, .15)), c: pending ? tone('amber', 800, 300) : tone('rose', 700, 300))
                else
                  T(k.label, s: 10.5, c: C.muted),
              ], gap: 2, x: CrossAxisAlignment.end),
            ], gap: 12),
          ),
        )),
      ], gap: 12),
    );
  }
}

const _quick = {'': 'সব', 'income': 'আয়', 'expense': 'ব্যয়'};
const _statusFilter = {'': 'সব অবস্থা', 'pending': 'অপেক্ষমাণ', 'approved': 'অনুমোদিত', 'rejected': 'বাতিল', 'mine': 'আমার লেখা'};

/* ---------------- লেনদেনের তালিকা (sliver) ---------------- */
class EntriesTab extends StatefulWidget {
  const EntriesTab({super.key, required this.scope, required this.tick, required this.onOpen});

  final FundScope scope;
  final int tick;
  final ValueChanged<J> onOpen;

  @override
  State<EntriesTab> createState() => _EntriesTabState();
}

class _EntriesTabState extends State<EntriesTab> {
  String _kind = '', _q = '', _err = '';
  late String _status = _all;
  int _limit = 40, _total = 0, _seq = 0;
  List<J> _items = [];
  bool _loading = true, _filters = false;
  Timer? _wait;

  String get _all => widget.scope.member ? '' : 'approved';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(EntriesTab old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _load();
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _pick({String? kind, String? status, String? q}) {
    setState(() {
      _kind = kind ?? _kind;
      _status = status ?? _status;
      _q = q ?? _q;
      _limit = 40;
      _loading = true;
    });
    _wait?.cancel();
    q == null ? _load() : _wait = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    final seq = ++_seq;
    if (mounted) setState(() => _loading = true);
    try {
      final r = await FundApi.entries(widget.scope.id, {'kind': _kind, 'status': _status == 'mine' ? '' : _status, 'mine': _status == 'mine' ? '1' : '', 'q': _q.trim(), 'page': 1, 'limit': _limit});
      if (!mounted || seq != _seq) return;
      _items = maps(r['items']);
      _total = numOf(r['total']).toInt();
      _err = '';
    } catch (e) {
      if (!mounted || seq != _seq) return;
      _err = errText(e);
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.scope.totals, member = widget.scope.member;
    final odd = _kind.isNotEmpty && !_quick.containsKey(_kind);
    final extra = odd || _status != _all;
    final active = joinParts([if (odd) kinds[_kind]?.label, if (_status.isNotEmpty) _statusFilter[_status]]);
    final on = _status == 'pending';
    Widget cell(String l, String v, [Color? c]) =>
        Padding(padding: pd(12, 10), child: vs([T(l, s: 11, c: C.muted, max: 1, align: TextAlign.center), T(v, s: 15, w: 700, c: c, max: 1, align: TextAlign.center)]));

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: box(
          dividedX([cell('মোট আয়', taka(t['income']), tone('emerald')), cell('মোট ব্যয়', taka(t['expense']), tone('rose')), cell('লেনদেন', '${bn(_total)}টি')]),
          bg: C.surface,
          bd: C.line,
          r: 12,
          mg: po(b: 12),
        ),
      ),
      PinnedHeaderSliver(
        child: box(
          vs([
            hs([
              ex(Input(
                value: _q,
                hint: 'নাম, খাত বা দোকান খুঁজুন',
                onChanged: (v) => _pick(q: v),
                p: po(l: 8, r: 12, t: 9, b: 9),
                lead: Padding(padding: po(l: 14), child: Ic('search', size: 17, c: C.muted)),
              )),
              Tap(
                onTap: () => setState(() => _filters = true),
                label: 'আরও বাছাই',
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    iconBox('list', size: 44, bd: extra ? C.brand : C.line, bg: extra ? C.brandA(.08) : C.surface, c: extra ? C.brand : C.muted),
                    if (extra) Positioned(right: -4, top: -4, child: box(null, w: 12, h: 12, r: 12, bg: C.solid, bd: C.surface2, bw: 2)),
                  ],
                ),
              ),
            ], gap: 8),
            hs([
              ex(Segments(value: _kind, onChange: (k) => _pick(kind: k), options: _quick, s: 14, full: true, r: 12, pad: 4, p: pd(0, 6))),
              if (member)
                Tap(
                  onTap: () => _pick(status: on ? '' : 'pending'),
                  child: box(T('অপেক্ষমাণ', s: 14, w: 600, c: on ? tone('amber', 800, 300) : C.muted), r: 12, bd: on ? tw('amber', 400) : C.line, bg: on ? tint('amber') : C.surface, p: pd(12, 9)),
                ),
            ], gap: 8),
            if (active.isNotEmpty && extra)
              hs([
                ex(TR([sp('বাছাই: ', c: C.muted), b(active)], s: 12.5)),
                Tap(onTap: () => _pick(kind: '', status: _all), child: T('মুছুন', s: 12.5, w: 600, c: C.brand)),
              ]),
          ], gap: 8),
          bg: C.surface2.withValues(alpha: .97),
          p: pd(0, 8),
        ),
      ),
      if (_err.isNotEmpty)
        SliverToBoxAdapter(child: Empty(_err))
      else if (_items.isEmpty)
        SliverToBoxAdapter(child: _loading ? vs([const Skel(h: 160), const Skel(h: 160)], gap: 12) : Empty(_q.isNotEmpty ? '“$_q” দিয়ে কিছু পাওয়া যায়নি।' : 'এখানে কোনো লেনদেন নেই।'))
      else
        SliverPadding(padding: po(t: 12), sliver: SliverList.list(children: [for (final s in entrySections(_items, onOpen: widget.onOpen)) Padding(padding: po(b: 12), child: s)])),
      SliverToBoxAdapter(
        child: vs([
          if (_total > _items.length && _items.isNotEmpty)
            Btn.soft(
              _loading ? 'আনা হচ্ছে…' : 'আরও দেখুন (${bn(_total - _items.length)}টি বাকি)',
              busy: _loading,
              p: pd(16, 12),
              onTap: () {
                _limit += 40;
                _load();
              },
            ),
          if (_filters) _filterSheet(member),
        ]),
      ),
    ]);
  }

  Widget _filterSheet(bool member) => Sheet(
        onClose: () => setState(() => _filters = false),
        title: 'বাছাই করুন',
        footer: Btn('দেখান', onTap: () => setState(() => _filters = false), full: true, r: 8),
        child: vs([
          const Lbl('লেনদেনের ধরন'),
          grid([
            for (final (k, l, icon) in [('', 'সব ধরন', 'grid'), for (final e in kinds.entries) (e.key, e.value.label, e.value.icon)])
              Tap(
                onTap: () => _pick(kind: k),
                child: box(
                  hs([Ic(icon, size: 17, c: _kind == k ? C.brand : C.ink), ex(T(l, s: 14, w: 500, c: _kind == k ? C.brand : null))], gap: 10),
                  r: 12,
                  p: pd(12, 10),
                  bd: _kind == k ? C.solid : C.line,
                  bg: _kind == k ? C.brandA(.08) : null,
                ),
              ),
          ]),
          if (member) ...[gapH(16), const Lbl('অবস্থা'), Chips(value: _status, onChange: (v) => _pick(status: v), options: _statusFilter)],
        ]),
      );
}

/* ---------------- এন্ট্রির বিস্তারিত ---------------- */
class EntryDetail extends StatefulWidget {
  const EntryDetail({super.key, required this.scope, required this.entry, required this.email, required this.onClose, required this.onEdit});

  final FundScope scope;
  final J entry;
  final String email;
  final VoidCallback onClose;
  final ValueChanged<J> onEdit;

  @override
  State<EntryDetail> createState() => _EntryDetailState();
}

class _EntryDetailState extends State<EntryDetail> {
  J? _full;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // ড্যাশবোর্ডের সংক্ষিপ্ত এন্ট্রিতে ইতিহাস থাকে না: পুরোটা আনা
    widget.entry['history'] != null ? _full = widget.entry : _load();
  }

  Future<void> _load() async {
    var full = widget.entry;
    try {
      full = maps((await FundApi.entries(widget.scope.id, {'id': idOf(widget.entry)}))['items']).firstOrNull ?? full;
    } catch (_) {}
    if (mounted) setState(() => _full = full);
  }

  void _done() {
    widget.scope.reload();
    widget.onClose();
  }

  Future<void> _act(J e, String action) async {
    String? reason;
    if (action == 'reject') {
      reason = await promptText(title: 'বাতিলের কারণ লিখুন (সবাই দেখতে পাবেন)', confirmText: 'বাতিল করুন', lines: 2);
      if (reason == null) return;
    } else if (!await confirmAction(title: 'অনুমোদন দেবেন?', text: '${taka(e['amount'])} হিসাবে যোগ হবে।', confirmText: 'অনুমোদন', danger: false)) {
      return;
    }
    if (mounted) setState(() => _busy = true);
    try {
      await FundApi.review(widget.scope.id, [e['_id']], action, reason);
      notifySuccess(action == 'reject' ? 'বাতিল করা হয়েছে' : 'অনুমোদিত');
      _done();
    } catch (err) {
      notifyError(err);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = _full ?? widget.entry;
    final scope = widget.scope;
    final k = kinds[e['kind']] ?? kinds['expense']!;
    final kind = e['kind'], status = e['status'];
    final mine = widget.email.isNotEmpty && mapOf(e['createdBy'])['email'] == widget.email.toLowerCase();
    final canEdit = (scope.event['status'] != 'closed' || scope.manager) && !truthy(e['linked']) && (scope.manager || (scope.member && status == 'pending' && mine));
    final admin = truthy(scope.me['admin']);
    final into = const {'income', 'refund', 'return'}.contains(kind);
    final rows = <(String, Object?)>[
      ('ধরন', k.label),
      ('তারিখ', dateBn(e['date'], Df.wdmy)),
      if (kind == 'income') ('আয়ের ধরন', fundSources[e['source']] ?? 'অন্যান্য'),
      if (kind == 'income') ('বিস্তারিত', e['sourceLabel']),
      (kind == 'income' ? 'কে দিয়েছেন' : kind == 'credit' || kind == 'settle' ? 'দোকান' : 'নাম/পক্ষ', e['party']),
      ('কার মাধ্যমে আনা', e['via']),
      ('খাত', e['category']),
      ('পরিমাণ', _qty(e)),
      if (kind == 'handover') ('যাঁর কাছ থেকে', e['holder']),
      if (kind == 'handover') ('যাঁর হাতে', e['toHolder']),
      if (kind != 'handover') (into ? 'টাকা জমা আছে' : kind == 'credit' ? 'দায়িত্বে' : 'টাকা দিয়েছেন', e['holder']),
      if (kind == 'credit') ('নগদ', 'এখনো দেওয়া হয়নি (দোকানের বাকি)'),
      if (truthy(e['advanceId']) && kind == 'expense') ('টাকা এসেছে', 'অগ্রিম থেকে'),
      ('মাধ্যম', fundMethods[e['method']] ?? e['method']),
      ('অবস্থা', entryStatus[status] ?? 'অনুমোদিত'),
      ('বাতিলের কারণ', e['rejectReason']),
      ('লিখেছেন', mapOf(e['createdBy'])['name']),
      (status == 'rejected' ? 'বাতিল করেছেন' : 'অনুমোদন দিয়েছেন', mapOf(e['approvedBy'])['name']),
    ].where((r) => truthy(r.$2)).toList();
    final red = tw('rose', 600);
    final approved = status == null || status == 'approved';
    return Sheet(
      onClose: widget.onClose,
      title: 'লেনদেনের বিস্তারিত',
      footer: !(canEdit || scope.manager || admin || approved)
          ? null
          : wr([
              if (approved) Btn.soft('প্রশ্ন করুন', icon: 'chat', iconSize: 16, r: 8, onTap: () => scope.ask(aboutEntry(e, entryTitle(e)))),
              if (admin && !truthy(e['linked']))
                Btn.soft('মুছুন', busy: _busy, r: 8, c: red, onTap: () async {
                  final done = await adminRun(
                    title: 'লেনদেনটি মুছে ফেলবেন?',
                    text: '${k.label} ${taka(e['amount'])} কোনো হিসাবে আর আসবে না। “মুছে ফেলা” তালিকা থেকে ফিরিয়ে আনা যাবে।',
                    ok: 'মুছে ফেলা হয়েছে',
                    fn: () => FundApi.removeEntry(scope.id, idOf(e)),
                  );
                  if (done) _done();
                }),
              if (canEdit) Btn.soft('বদলান', icon: 'edit', iconSize: 15, r: 8, onTap: _full == null ? null : () => widget.onEdit(e)),
              if (scope.manager && status != 'approved') Btn('অনুমোদন', busy: _busy, r: 8, bg: tw('emerald', 600), c: Colors.white, onTap: () => _act(e, 'approve')),
              if (scope.manager && status != 'rejected' && !truthy(e['linked'])) Btn.soft('বাতিল', busy: _busy, r: 8, c: red, onTap: () => _act(e, 'reject')),
            ], gap: 8),
      child: vs([
        box(
          vs([
            T('${k.sign}${taka(e['amount'])}', s: 30, w: 700, c: k.tone, deco: status == 'rejected' ? TextDecoration.lineThrough : null, align: TextAlign.center),
            gapH(4),
            T(entryTitle(e), w: 600, align: TextAlign.center),
          ]),
          bg: k.bg,
          r: 8,
          p: pa(16),
        ),
        gapH(16),
        divided([
          for (final (l, v) in rows) Padding(padding: pd(0, 8), child: hs([SizedBox(width: 128, child: T(l, s: 14, c: C.muted)), ex(T(str(v), s: 14, w: 500))], gap: 12, x: top)),
        ]),
        if (truthy(e['note'])) box(T(str(e['note']), s: 14), mg: po(t: 12), bg: C.lineA(.35), r: 12, p: pa(12)),
        if (truthy(e['receipt']))
          Tap(
            onTap: () => openPhotos(context, [str(e['receipt'])]),
            child: box(
              ConstrainedBox(constraints: const BoxConstraints(maxHeight: 288), child: CachedNetworkImage(imageUrl: str(e['receipt']), fit: BoxFit.contain, placeholder: (_, __) => const SizedBox(height: 200, child: PhotoSkeleton()), errorWidget: (_, __, ___) => const SizedBox(height: 200, child: DefaultPhoto()))),
              mg: po(t: 12),
              bd: C.line,
              r: 8,
              clip: true,
            ),
          ),
        Padding(padding: po(t: 20, b: 12), child: const T('পরিবর্তনের ইতিহাস', w: 700)),
        _full == null ? T('আনা হচ্ছে…', s: 14, c: C.muted) : History(e['history']),
      ]),
    );
  }
}

/* ---------------- অনুমোদন (sliver) ---------------- */
class ReviewTab extends StatefulWidget {
  const ReviewTab({super.key, required this.scope, required this.tick, required this.onOpen});

  final FundScope scope;
  final int tick;
  final ValueChanged<J> onOpen;

  @override
  State<ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<ReviewTab> {
  List<J>? _items;
  Set<String> _sel = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ReviewTab old) {
    super.didUpdateWidget(old);
    if (old.tick != widget.tick) _load();
  }

  Future<void> _load() async {
    try {
      final items = maps((await FundApi.entries(widget.scope.id, {'status': 'pending', 'limit': 500}))['items']);
      if (mounted) {
        setState(() {
          _items = items;
          _sel = {};
        });
      }
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _run(String action) async {
    final ids = _sel.toList();
    String? reason;
    if (action == 'reject') {
      reason = await promptText(title: '${bn(ids.length)}টি এন্ট্রি বাতিলের কারণ', confirmText: 'বাতিল করুন', lines: 2);
      if (reason == null) return;
    }
    if (mounted) setState(() => _busy = true);
    try {
      final r = await FundApi.review(widget.scope.id, ids, action, reason);
      notifySuccess('${bn(r['changed'])}টি ${action == 'reject' ? 'বাতিল' : 'অনুমোদিত'}');
      widget.scope.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null || items.isEmpty) return SliverToBoxAdapter(child: Empty(items == null ? 'আনা হচ্ছে…' : 'অনুমোদনের অপেক্ষায় কিছু নেই। ✓'));
    final total = items.where((e) => _sel.contains(idOf(e))).fold<double>(0, (a, e) => a + numOf(e['amount']));
    final all = _sel.length == items.length;
    final run = _sel.isEmpty ? null : _run;
    return SliverMainAxisGroup(slivers: [
      PinnedHeaderSliver(
        child: box(
          box(
            wr([
              Check(value: all, size: 20, onChange: (_) => setState(() => _sel = all ? {} : {for (final e in items) idOf(e)}), child: T('সব (${bn(items.length)})', s: 14, w: 600)),
              T(_sel.isEmpty ? 'বাছাই করুন' : '${bn(_sel.length)}টি · ${taka(total)}', s: 14, c: C.muted),
              Btn.soft('বাতিল', busy: _busy, r: 8, p: pd(16, 8), c: tw('rose', 600), onTap: run == null ? null : () => run('reject')),
              Btn('অনুমোদন দিন', busy: _busy, s: 14, r: 8, p: pd(24, 8), bg: tw('emerald', 600), c: Colors.white, onTap: run == null ? null : () => run('approve')),
            ], gap: 8),
            bg: C.surface,
            bd: C.line,
            r: 8,
            p: pa(12),
          ),
          bg: C.surface2,
          p: po(b: 12),
        ),
      ),
      SliverList.list(children: [
        for (final s in entrySections(items, onOpen: widget.onOpen, selected: _sel, onToggle: (id) => setState(() => _sel.contains(id) ? _sel.remove(id) : _sel.add(id)))) Padding(padding: po(b: 12), child: s),
      ]),
    ]);
  }
}
