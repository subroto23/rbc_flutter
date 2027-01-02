import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/receipt.dart';

/*
 * প্রণামীর তালিকা: সারাংশ → খুঁজুন/ছাঁকুন → নামের তালিকা → নামে চাপ দিলে নিচ থেকে একটি পাতা (ধার্য, জমা, বিয়োগ, ইতিহাস)।
 * তহবিলের "চাঁদা" ট্যাব আর ড্যাশবোর্ডের "পূজার প্রণামী" দুই জায়গাতেই এই একই অংশ; শুধু [PronamiApi] আলাদা।
 */
class PronamiApi {
  const PronamiApi({required this.addMany, required this.edit, required this.pay, required this.payments, this.receipt, this.setHolder, this.remove, this.collect, this.ask});

  /// কতজন আগে থেকেই ছিলেন, তা ফেরত দেয়
  final Future<int> Function(List<J> rows) addMany;
  final Future<void> Function(String id, J body) edit;
  final Future<J> Function(String id, J body) pay;
  final Future<List<J>> Function(String id) payments;
  final Future<J> Function(String id, String payId)? receipt;
  final Future<void> Function(String id, String payId, String holder)? setHolder;
  final Future<void> Function(String id)? remove;
  final void Function(J row)? collect, ask;
}

/// কার হাতে জমা হচ্ছে; [pick] = ম্যানেজার, যে কারো নাম দিতে পারেন
class PronamiCash {
  const PronamiCash({this.holders = const [], this.people = const [], this.myName = '', this.pick = false});

  final List<J> holders;
  final List<String> people;
  final String myName;
  final bool pick;

  double handOf(String name) => numOf(holders.where((h) => h['name'] == (name.isEmpty ? nobody : name)).firstOrNull?['balance']);
}

String _state(J r) {
  final amount = numOf(r['amount']), paid = numOf(r['paid']);
  return amount > 0 && paid >= amount ? 'done' : paid > 0 ? 'part' : amount > 0 ? 'due' : 'none';
}

double _due(J r) {
  final d = numOf(r['amount']) - numOf(r['paid']);
  return d > 0 ? d : 0;
}

Widget _bar(num paid, num amount, {bool thin = false}) =>
    Bar(paid, amount, h: thin ? 6 : 10, c: paid >= amount && paid > 0 ? tw('emerald', 500) : tw('amber', 500));

class PronamiBoard extends StatefulWidget {
  const PronamiBoard({
    super.key,
    required this.rows,
    required this.api,
    required this.onChanged,
    this.write = false,
    this.minus = false,
    this.remove = false,
    this.info = false,
    this.closedNote = '',
    this.emptyText = 'এই তালিকায় এখনো কেউ নেই',
    this.listId = '',
    this.cash,
    this.before = const [],
  });

  final List<J> rows;
  final PronamiApi api;
  final Future<void> Function() onChanged;
  final bool write, minus, remove, info;
  final String closedNote, emptyText, listId;
  final PronamiCash? cash;

  /// তালিকার উপরে বসার অংশ
  final List<Widget> before;

  @override
  State<PronamiBoard> createState() => _PronamiBoardState();
}

/// স্ক্রলের ভেতরের অংশ (sliver), যাতে খোঁজার বার উপরে আটকে থাকে
class _PronamiBoardState extends State<PronamiBoard> {
  String _q = '', _view = '';
  (String, bool)? _open; // (id, সরাসরি জমা)
  bool _adding = false;

  @override
  Widget build(BuildContext context) {
    final list = widget.rows;
    double sum(double Function(J) f) => list.fold(0.0, (a, r) => a + f(r));
    final amount = sum((r) => numOf(r['amount'])), paid = sum((r) => numOf(r['paid'])), due = sum(_due);
    final done = list.where((r) => _state(r) == 'done').length, dueN = list.where((r) => _due(r) > 0).length;
    final q = _q.trim().toLowerCase();
    final shown = [
      for (final r in list)
        if (q.isEmpty || '${r['name']} ${str(r['group'])}'.toLowerCase().contains(q))
          if (_view.isEmpty || (_view == 'due' ? _due(r) > 0 : _state(r) == 'done')) r,
    ];
    final current = _open == null ? null : list.where((r) => idOf(r) == _open!.$1).firstOrNull;

    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: po(b: 12),
          child: vs([
            ...widget.before,
            box(
              vs([
                hs([
                  ex(vs([
                    T('আদায় হয়েছে', s: 12, w: 500, c: C.muted),
                    T(tk(paid), s: 30, w: 700, c: tone('emerald')),
                    T('মোট ধার্য ${tk(amount)} · ${bn(pct(paid, amount).round())}%', s: 14, c: C.muted),
                  ])),
                  vs([
                    T('বাকি', s: 12, w: 500, c: C.muted),
                    T(tk(due), s: 20, w: 700, c: tw('rose', 600)),
                    T('${bn(dueN)} জনের কাছে', s: 12, c: C.muted),
                  ], x: CrossAxisAlignment.end),
                ], gap: 24, x: CrossAxisAlignment.end),
                gapH(12),
                _bar(paid, amount),
                gapH(8),
                T('${bn(done)} / ${bn(list.length)} জন পুরো দিয়েছেন', s: 12, c: C.muted),
              ]),
              bg: C.surface,
              bd: C.line,
              r: 16,
              p: pa(16),
            ),
            if (widget.closedNote.isNotEmpty) note('🔒 ${widget.closedNote}', s: 14, lh: 20, bg: C.lineA(.4), r: 12, p: pd(16, 12)),
          ], gap: 12),
        ),
      ),
      PinnedHeaderSliver(
        child: box(
          vs([
            hs([
              ex(Input(
                value: _q,
                hint: 'নাম খুঁজুন',
                onChanged: (v) => setState(() => _q = v),
                p: po(l: 10, r: 12, t: 10, b: 10),
                lead: Padding(padding: po(l: 12), child: Ic('search', size: 17, c: C.muted)),
              )),
              if (widget.write) Btn('নাম যোগ', icon: 'plus', iconSize: 16, onTap: () => setState(() => _adding = true)),
            ], gap: 8),
            Segments(
              value: _view,
              onChange: (v) => setState(() => _view = v),
              options: {'': 'সবাই ${bn(list.length)}', 'due': 'বাকি ${bn(dueN)}', 'done': 'পরিশোধিত ${bn(done)}'},
              full: true,
              s: 14,
              r: 12,
              pad: 4,
              p: pd(0, 6),
            ),
          ], gap: 8),
          bg: C.surface2.withValues(alpha: .97),
          p: pd(0, 6),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: po(t: 12),
          child: Stack(children: [
            if (list.isEmpty)
              Dashed(
                r: 16,
                p: pd(20, 40),
                child: SizedBox(
                  width: double.infinity,
                  child: vs([
                    T(widget.emptyText, w: 600, align: TextAlign.center),
                    if (widget.write) Padding(padding: po(t: 16), child: Btn('গ্রামবাসীর নাম যোগ করুন', onTap: () => setState(() => _adding = true))),
                  ], x: CrossAxisAlignment.center),
                ),
              )
            else if (shown.isEmpty)
              Padding(padding: pd(0, 32), child: Center(child: T('কাউকে পাওয়া যায়নি', s: 14, c: C.muted)))
            else
              box(divided([for (final r in shown) _row(r)]), bg: C.surface, bd: C.line, r: 16, clip: true),
            if (current != null)
              _PersonSheet(
                key: ValueKey(idOf(current)),
                row: current,
                board: widget,
                startPay: _open!.$2,
                onClose: () => setState(() => _open = null),
              ),
            if (_adding) _AddNames(board: widget, onClose: () => setState(() => _adding = false)),
          ]),
        ),
      ),
    ]);
  }

  Widget _row(J r) {
    final st = _state(r), due = _due(r), amount = numOf(r['amount']), paid = numOf(r['paid']);
    final name = str(r['name']);
    void open([bool pay = false]) => setState(() => _open = (idOf(r), pay));
    final (bg, c) = switch (st) {
      'done' => (tint('emerald', 100, .15), tone('emerald', 700, 300)),
      'part' => (tint('amber', 100, .15), tone('amber', 700, 300)),
      _ => (C.lineA(.6), C.muted),
    };
    return Padding(
      padding: pd(12, 8),
      child: hs([
        ex(Tap(
          onTap: open,
          child: hs([
            box(Center(child: st == 'done' ? Ic('check', size: 15, c: c, stroke: 2.6) : T(firstLetterOf(name), s: 14, w: 700, c: c)), w: 32, h: 32, r: 99, bg: bg),
            ex(vs([
              TR([sp(name), if (truthy(r['group'])) sp('  ${r['group']}', s: 12, w: 400, c: C.muted)], w: 600, max: 1),
              gapH(2),
              hs([
                SizedBox(width: 56, child: _bar(paid, amount, thin: true)),
                ex(T(amount > 0 ? '${tk(paid)} / ${tk(amount)}' : paid > 0 ? 'দিয়েছেন ${tk(paid)}' : 'ধার্য হয়নি', s: 12, c: C.muted, max: 1)),
              ], gap: 8),
            ])),
          ], gap: 10),
        )),
        if (widget.write && due > 0)
          Tap(
            onTap: () => r['linked'] == false && widget.api.collect != null ? widget.api.collect!(r) : open(true),
            child: box(const T('জমা', s: 12, w: 700, c: Colors.white), bg: tw('emerald', 600), r: 99, p: pd(14, 6)),
          )
        else if (st == 'done')
          T('পরিশোধিত', s: 12, w: 600, c: tone('emerald', 700, 300))
        else if (widget.write && amount == 0)
          Tap(onTap: open, child: box(T('ধার্য করুন', s: 12, w: 600, c: C.muted), bd: C.line, r: 99, p: pd(12, 6)))
        else if (due > 0)
          T('বাকি ${tk(due)}', s: 12, w: 600, c: tw('rose', 600)),
      ], gap: 10),
    );
  }
}

/* ---------- নাম যোগ: গ্রামবাসীর নাম এক চাপে, প্রতিটির পাশে ধার্য ---------- */
class _AddNames extends StatefulWidget {
  const _AddNames({required this.board, required this.onClose});

  final PronamiBoard board;
  final VoidCallback onClose;

  @override
  State<_AddNames> createState() => _AddNamesState();
}

class _AddNamesState extends State<_AddNames> {
  late final _known = {for (final r in widget.board.rows) _low(r['name'])};
  late List<J> _rows = widget.board.rows.isEmpty ? [for (final n in villageNames) _line(n)] : [_line('')];
  String _same = '';
  bool _busy = false;

  static String _low(Object? v) => str(v).trim().toLowerCase();
  static J _line(String name, [String amount = '']) => {'name': name, 'amount': amount, 'k': UniqueKey()};

  List<J> get _ready => [for (final r in _rows) if (_low(r['name']).isNotEmpty) r];

  Future<void> _save() async {
    final ready = _ready;
    setState(() => _busy = true);
    try {
      final skipped = await widget.board.api.addMany([for (final x in ready) {'name': str(x['name']).trim(), 'amount': numOf(x['amount'])}]);
      notifySuccess('${bn(ready.length - skipped)} জন যোগ হয়েছেন${skipped > 0 ? ' · ${bn(skipped)} জন আগে থেকেই ছিলেন' : ''}');
      widget.board.onChanged();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _bring(List<J> prev) => setState(() {
        final seen = {..._known, for (final r in _rows) _low(r['name'])};
        final fresh = [for (final r in prev) if (_low(r['name']).isNotEmpty && seen.add(_low(r['name']))) _line(str(r['name']), truthy(r['amount']) ? plain(r['amount']) : '')];
        if (fresh.isEmpty) notifySuccess('ওই তালিকার সবাই এখানে আগেই আছেন');
        _rows = [..._ready, ...fresh];
      });

  @override
  Widget build(BuildContext context) {
    final ready = _ready.length;
    final inRows = {for (final r in _rows) _low(r['name'])};
    final missing = [for (final n in villageNames) if (!_known.contains(_low(n)) && !inRows.contains(_low(n))) n];
    final dup = _rows.any((r) => _known.contains(_low(r['name'])));
    return Sheet(
      onClose: widget.onClose,
      title: 'নাম যোগ করুন',
      footer: Btn(_busy ? 'যোগ হচ্ছে…' : '${bn(ready)} জনকে তালিকায় যোগ করুন', full: true, p: pd(24, 12), onTap: _busy || ready == 0 ? null : _save),
      child: vs([
        if (missing.isNotEmpty)
          Padding(
            padding: po(b: 12),
            child: Tap(
              onTap: () => setState(() => _rows = [..._ready, for (final n in missing) _line(n, _same)]),
              child: Dashed(
                r: 12,
                w: 2,
                c: C.brandA(.45),
                p: pd(16, 12),
                child: hs([
                  box(Center(child: T('+', s: 18, w: 700, c: C.brand)), w: 36, h: 36, r: 99, bg: C.brandA(.12)),
                  ex(vs([const T('গ্রামবাসীর নাম বসান', w: 700), T('${bn(missing.length)} জনের নাম এক চাপে', s: 12, c: C.muted)])),
                ], gap: 12),
              ),
            ),
          ),
        _CopyFrom(listId: widget.board.listId, onRows: _bring),
        box(
          hs([
            const T('সবার ধার্য একই?', s: 14),
            ex(Input(value: _same, number: true, allow: moneyChars, hint: 'যেমন ৫০০', r: 8, p: pd(12, 7), onChanged: (v) => setState(() => _same = v))),
            Btn.soft('সবাইকে দিন', r: 8, p: pd(12, 7), onTap: _same.isEmpty ? null : () => setState(() => _rows = [for (final r in _rows) {...r, 'amount': _same}])),
          ], gap: 8),
          bg: C.lineA(.35),
          r: 12,
          p: pa(10),
        ),
        gapH(12),
        vs([
          for (final r in _rows)
            hs(key: r['k'] as Key, [
              ex(Input(value: str(r['name']), hint: 'নাম', r: 8, p: pd(12, 9), bd: _known.contains(_low(r['name'])) ? tw('amber', 400) : null, onChanged: (v) => setState(() => r['name'] = v))),
              SizedBox(width: 96, child: Input(value: str(r['amount']), number: true, allow: moneyChars, hint: 'ধার্য', r: 8, p: pd(12, 9), onChanged: (v) => setState(() => r['amount'] = v))),
              IconBtn(
                onTap: () => setState(() => _rows = _rows.length > 1 ? [for (final x in _rows) if (!identical(x, r)) x] : [_line('')]),
                label: 'বাদ দিন',
                child: Ic('close', size: 15, c: C.muted),
              ),
            ], gap: 8),
        ], gap: 8),
        if (dup) Padding(padding: po(t: 8), child: T('হলুদ নামগুলো তালিকায় আগে থেকেই আছে; আবার যোগ হবে না।', s: 12, c: tone('amber', 700, 300))),
        gapH(12),
        Align(alignment: Alignment.centerLeft, child: Tap(onTap: () => setState(() => _rows = [..._rows, _line('', _same)]), child: T('+ আরেকটি নাম', s: 14, w: 600, c: C.brand))),
        gapH(12),
        T('ধার্য এখন না দিলেও চলে; পরে নামে চাপ দিয়ে দেওয়া যায়।', s: 12, c: C.muted),
      ]),
    );
  }
}

/// আগের কোনো তালিকা থেকে শুধু নাম আর ধার্য এনে নিচের ঘরে বসানো। জমা আসে না, আগের তালিকাও বদলায় না।
class _CopyFrom extends StatefulWidget {
  const _CopyFrom({required this.listId, required this.onRows});

  final String listId;
  final ValueChanged<List<J>> onRows;

  @override
  State<_CopyFrom> createState() => _CopyFromState();
}

class _CopyFromState extends State<_CopyFrom> {
  bool _open = false, _busy = false;
  List<J>? _camps;
  String _from = '';

  Future<void> _start() async {
    setState(() => _open = true);
    if (_camps != null) return;
    List<J> list;
    try {
      list = [for (final c in await FundApi.campaigns()) if (idOf(c) != widget.listId) c];
    } catch (_) {
      list = [];
    }
    if (!mounted) return;
    setState(() {
      _camps = list;
      _from = list.isEmpty ? '' : idOf(list.first);
    });
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final prev = await FundApi.campaignNames(_from);
      if (prev.isEmpty) throw const UiError('ওই তালিকায় কোনো নাম নেই');
      widget.onRows(prev);
      if (mounted) setState(() => _open = false);
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return Padding(
        padding: po(b: 12),
        child: Tap(
          onTap: _start,
          child: box(
            hs([
              Ic('history', c: C.brand),
              ex(vs([const T('আগের তালিকা থেকে নাম ও ধার্য আনুন', s: 14, w: 700), T('জমা আসবে না, শূন্য থেকে শুরু; আগের তালিকা বদলাবে না', s: 12, c: C.muted)])),
            ], gap: 12),
            bd: C.line,
            r: 12,
            p: pd(16, 10),
          ),
        ),
      );
    }
    final camps = _camps;
    return box(
      vs([
        const T('কোন তালিকার নাম ও ধার্য আনবেন?', s: 14, w: 600),
        if (camps == null)
          const Skel(h: 40, r: 8)
        else if (camps.isEmpty)
          T('আনার মতো আগের কোনো তালিকা নেই।', s: 14, c: C.muted)
        else
          hs([
            ex(Pick(value: _from, hint: 'তালিকা খুঁজুন', r: 8, p: pd(12, 8), style: ts(14), onChange: (v) => setState(() => _from = v), options: [for (final c in camps) Opt(str(c['title']), value: idOf(c))])),
            Btn(_busy ? 'আনা হচ্ছে…' : 'আনুন', s: 14, r: 8, p: pd(16, 8), onTap: _busy || _from.isEmpty ? null : _load),
          ], gap: 8),
        T('শুধু নাম আর ধার্য এই তালিকার ঘরে বসবে; দেখে নিয়ে বদলাতে পারবেন। আগের তালিকার হিসাবে কোনো পরিবর্তন হবে না।', s: 12, c: C.muted),
      ], gap: 8),
      mg: po(b: 12),
      bd: C.brandA(.4),
      bg: C.brandA(.04),
      r: 12,
      p: pa(12),
    );
  }
}

/* ---------- একজন: ধার্য, জমা (বারবার), বিয়োগ, ইতিহাস ---------- */
class _PersonSheet extends StatefulWidget {
  const _PersonSheet({super.key, required this.row, required this.board, required this.startPay, required this.onClose});

  final J row;
  final PronamiBoard board;
  final bool startPay;
  final VoidCallback onClose;

  @override
  State<_PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<_PersonSheet> {
  late String _tab = widget.startPay || numOf(row['amount']) > 0 ? 'pay' : 'info';
  late final J f = {'name': str(row['name']), 'amount': numOf(row['amount']) > 0 ? plain(row['amount']) : '', 'group': str(row['group']), 'phone': str(row['phone'])};
  // অঙ্ক খালি থাকে: যিনি জমা নিচ্ছেন তিনি নিজে লিখবেন
  String _amount = '', _note = '', _given = '', _date = todayIso(), _holder = '';
  bool _minus = false, _calc = false, _busy = false;
  List<J>? _history;
  String? _receiptFor;
  (String, String)? _moving; // (payId, নতুন হাত)

  J get row => widget.row;
  PronamiBoard get b_ => widget.board;
  PronamiApi get api => b_.api;
  PronamiCash? get cash => b_.cash;
  String get _id => idOf(row);
  String get _name => str(row['name']);

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    List<J> h;
    try {
      h = await api.payments(_id);
    } catch (_) {
      h = [];
    }
    if (mounted) setState(() => _history = h);
  }

  Future<bool> _run(Future<void> Function() fn, String ok) async {
    setState(() => _busy = true);
    try {
      await fn();
      notifySuccess(ok);
      b_.onChanged();
      return true;
    } catch (e) {
      notifyError(e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay() async {
    final v = numOf(_amount), paid = numOf(row['paid']);
    if (!(v > 0)) return notifyError('টাকার পরিমাণ লিখুন');
    if (_minus && v > paid) return notifyError('জমা আছে ${tk(paid)}; এর বেশি বিয়োগ করা যায় না');
    final g = _calc && !_minus ? numOf(_given) : 0.0;
    if (_calc && !_minus && _given.trim().isNotEmpty && g < v) return notifyError('দিলেন ${tk(g)}, কিন্তু জমা ${tk(v)}; দেওয়া টাকা কম হতে পারে না');
    J? done;
    final ok = await _run(() async {
      done = await api.pay(_id, {
        'amount': v,
        'minus': _minus,
        'note': _note,
        'date': _date,
        if (g > 0) 'given': g,
        if ((cash?.pick ?? false) && _holder.trim().isNotEmpty) 'holder': _holder.trim(),
      });
    }, _minus ? '${tk(v)} বিয়োগ হয়েছে' : '$_name: ${tk(v)} জমা হয়েছে');
    if (!ok || !mounted) return;
    setState(() {
      _amount = _note = _given = '';
      _minus = false;
      // প্রতিটি জমার পর রশিদ: ছবি/PDF নামানো ও শেয়ার
      if (api.receipt != null && truthy(done?['_id'])) _receiptFor = idOf(done!);
    });
    _loadHistory();
  }

  Future<void> _move() async {
    final (payId, to) = _moving!;
    if (to.trim().isEmpty) return notifyError('কার হাতে, নামটি লিখুন');
    if (await _run(() => api.setHolder!(_id, payId, to.trim()), 'এখন ${to.trim()}-এর হাতে') && mounted) {
      setState(() => _moving = null);
      _loadHistory();
    }
  }

  Future<void> _remove() async {
    final has = numOf(row['paid']) > 0;
    if (!await confirmAction(title: '$_name-কে তালিকা থেকে মুছবেন?', text: has ? 'জমা থাকলে মোছা যায় না; আগে বিয়োগ করে শূন্য করুন।' : 'শুধু এই তালিকা থেকে সরবে।', confirmText: 'মুছুন')) return;
    if (await _run(() => api.remove!(_id), 'মুছে ফেলা হয়েছে')) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final canPay = row['linked'] != false;
    Widget cell(String l, Object? v, Color bg, [Color? c]) =>
        box(vs([T(l, s: 11, c: C.muted, align: TextAlign.center), T(tk(v), w: 700, c: c, align: TextAlign.center)]), bg: bg, r: 12, p: pd(0, 10));
    return Sheet(
      onClose: widget.onClose,
      title: _name,
      child: vs([
        grid([
          cell('ধার্য', row['amount'], C.lineA(.35)),
          cell('জমা', row['paid'], tint('emerald'), tone('emerald')),
          cell('বাকি', _due(row), tint('rose'), tw('rose', 600)),
        ], cols: 3),
        if (b_.write) ...[
          gapH(16),
          Segments(value: _tab, onChange: (v) => setState(() => _tab = v), options: const {'pay': '৳ জমা নিন', 'info': 'ধার্য ও তথ্য'}, full: true, s: 14, r: 12, pad: 4, p: pd(0, 8)),
          gapH(12),
          if (_tab == 'info')
            _info()
          else if (canPay)
            _payForm()
          else
            Btn(
              'জমা লিখুন',
              full: true,
              bg: tw('emerald', 600),
              c: Colors.white,
              p: pd(24, 12),
              onTap: () {
                widget.onClose();
                api.collect?.call(row);
              },
            ),
        ],
        if (api.ask != null) ...[
          gapH(16),
          Btn.soft('এটি নিয়ে প্রশ্ন করুন', icon: 'chat', iconSize: 16, full: true, onTap: () {
            widget.onClose();
            api.ask!(row);
          }),
        ],
        gapH(20),
        const T('জমার ইতিহাস', s: 14, w: 700),
        gapH(8),
        if (_history == null)
          const Skel(h: 56, a: .4)
        else if (_history!.isEmpty)
          T('এখনো কোনো জমা নেই।', s: 14, c: C.muted)
        else
          box(divided([for (final x in _history!) _past(x)]), bd: C.line, r: 12),
        if (_receiptFor != null)
          ReceiptSheet(key: ValueKey(_receiptFor), load: () => api.receipt!(_id, _receiptFor!), onClose: () => setState(() => _receiptFor = null)),
      ]),
    );
  }

  Widget _info() {
    Widget text(String k, String label, {bool number = false, bool phone = false, TextStyle? style, String? hint}) =>
        field(label, Input(value: str(f[k]), number: number, phone: phone, allow: number ? moneyChars : null, hint: hint, style: style, onChanged: (v) => setState(() => f[k] = v)));
    return vs([
      text('name', 'নাম'),
      text('amount', 'ধার্য টাকা', number: true, hint: '০', style: ts(18, w: 700)),
      if (b_.info) hs([ex(text('group', 'পাড়া (ঐচ্ছিক)')), ex(text('phone', 'ফোন (ঐচ্ছিক)', phone: true))], gap: 8),
      Btn(
        _busy ? 'সংরক্ষণ…' : 'সংরক্ষণ করুন',
        full: true,
        p: pd(24, 12),
        onTap: _busy || str(f['name']).trim().isEmpty ? null : () => _run(() => api.edit(_id, {...f, 'name': str(f['name']).trim(), 'amount': numOf(f['amount'])}), 'সংরক্ষিত'),
      ),
      if (b_.remove && api.remove != null) Tap(onTap: _busy ? null : _remove, child: Padding(padding: pd(0, 8), child: T('তালিকা থেকে মুছুন', s: 14, w: 600, c: tw('rose', 600), align: TextAlign.center))),
    ], gap: 12);
  }

  Widget _quick(List<int> values, String now, String hue, ValueChanged<String> pick) => wr([
        for (final v in values)
          () {
            final on = numOf(now) == v;
            return Tap(
              onTap: () => pick('$v'),
              child: box(T(tk(v), s: 12, w: 600, c: on ? tone(hue, 800, 300) : null), bd: on ? tw(hue, 600) : C.line, bg: on ? tint(hue) : null, r: 99, p: pd(12, 4)),
            );
          }(),
      ], gap: 6);

  Widget _taka(double s) => Padding(padding: po(l: 14), child: T('৳', s: s, w: 600, c: C.muted));

  Widget _payForm() {
    final v = numOf(_amount), g = numOf(_given), c = cash;
    final holder = c == null ? '' : (c.pick && _holder.trim().isNotEmpty ? _holder.trim() : c.myName);
    Widget side(bool minus, String label) {
      final on = _minus == minus, hue = minus ? 'rose' : 'emerald', off = minus && numOf(row['paid']) <= 0;
      return Opacity(
        opacity: off ? .4 : 1,
        child: Tap(
          onTap: off ? null : () => setState(() => _minus = minus),
          child: box(T(label, s: 14, w: 600, c: on ? Colors.white : null, align: TextAlign.center), bg: on ? tw(hue, 600) : null, bd: on ? tw(hue, 600) : C.line, r: 8, p: pd(0, 6)),
        ),
      );
    }

    return vs([
      if (b_.minus) Padding(padding: po(b: 8), child: hs([ex(side(false, '+ জমা')), ex(side(true, '− ভুল জমা বিয়োগ'))], gap: 8)),
      TR([sp('${_minus ? 'কত টাকা বিয়োগ করবেন' : 'কত টাকা জমা দিচ্ছেন'} '), sp('*', c: tw('rose', 600))], s: 14, lh: 28.9, w: 600, c: C.ink.withValues(alpha: .85)),
      Input(
        value: _amount,
        autofocus: widget.startPay,
        number: true,
        allow: moneyChars,
        hint: 'টাকার অঙ্ক লিখুন',
        style: ts(18, w: 600),
        lead: _taka(18),
        p: po(l: 10, r: 12, t: 12, b: 12),
        onChanged: (x) => setState(() => _amount = x),
      ),
      if (!_minus) ...[
        gapH(8),
        _quick(const [100, 200, 500, 1000], _amount, 'emerald', (x) => setState(() => _amount = x)),
        gapH(12),
        _calculator(v, g),
      ],
      gapH(12),
      hs([
        ex(field(_minus ? 'কেন বিয়োগ' : 'নোট', Input(value: _note, r: 8, style: ts(14), p: pd(12, 13), hint: _minus ? 'যেমন: ভুল করে লেখা' : 'যেমন: দুই কিস্তির প্রথমটি', onChanged: (x) => setState(() => _note = x)), opt: '(ঐচ্ছিক)')),
        SizedBox(width: 152, child: field('তারিখ', DateInput(value: _date, max: todayIso(), r: 8, p: pd(12, 11), onChanged: (x) => setState(() => _date = x)))),
      ], gap: 8, x: CrossAxisAlignment.end),
      if (c != null) ...[
        gapH(12),
        Lbl(_minus ? 'কার হাত থেকে টাকা কমবে' : 'টাকা কার কাছে জমা হচ্ছে'),
        if (c.pick) ...[
          Combo(value: _holder, live: true, r: 8, hint: c.myName.isEmpty ? 'আপনি নিজে' : '${c.myName} (আপনি)', options: opts(c.people), onChange: (x, _) => setState(() => _holder = x)),
          gapH(4),
          T('খালি রাখলে টাকা আপনার নিজের হাতে ধরা হবে।', s: 11, c: C.muted),
        ] else
          box(TR([b(c.myName.isEmpty ? 'আপনি' : c.myName), sp('  (আপনার নিজের হাতে)', s: 12, c: C.muted)], s: 14), bg: C.lineA(.35), r: 8, p: pd(12, 8)),
        if (holder.isNotEmpty && v > 0)
          Padding(
            padding: po(t: 6),
            child: box(
              TR([
                sp('$holder-এর হাতে এখন ${tk(c.handOf(holder))} → ${_minus ? 'বিয়োগের' : 'জমার'} পর '),
                b(tk(c.handOf(holder) + (_minus ? -v : v)), c: _minus ? tw('rose', 600) : tone('emerald')),
              ], s: 12, c: C.muted),
              bg: C.lineA(.25),
              r: 8,
              p: pd(12, 6),
            ),
          ),
      ],
      gapH(12),
      Btn(
        _busy ? 'লেখা হচ্ছে…' : _minus ? 'বিয়োগ করুন' : 'জমা করুন${v > 0 ? ' · ${tk(v)}' : ''}',
        busy: _busy,
        full: true,
        s: 16,
        bg: tw(_minus ? 'rose' : 'emerald', 600),
        c: Colors.white,
        p: pd(24, 12),
        onTap: _pay,
      ),
      gapH(8),
      T('একজন যতবার খুশি দিতে পারেন; প্রতিটি জমা নিচের ইতিহাসে থাকে।', s: 12, c: C.muted, align: TextAlign.center),
    ]);
  }

  Widget _calculator(double v, double g) {
    Widget cell(String l, num n, {Color? c, double? s}) => Padding(padding: pd(0, 8), child: vs([T(l, s: 11, c: C.muted, align: TextAlign.center), T(tk(n), s: s ?? 17, w: 700, c: c, align: TextAlign.center)]));
    return box(
      vs([
        Tap(
          onTap: () => setState(() => _calc = !_calc),
          child: Padding(
            padding: pd(12, 10),
            child: hs([
              iconBox('scale', size: 32, icon_: 16, r: 8, bg: tint('sky'), c: tone('sky', 700, 300)),
              const Expanded(child: T('ক্যালকুলেটর: কত দিলেন, কত ফেরত', s: 14, w: 600)),
              T(_calc ? 'বন্ধ' : 'চালু করুন', s: 12, c: C.muted),
            ], gap: 10),
          ),
        ),
        if (_calc)
          box(
            vs([
              const Lbl('হাতে কত টাকা দিলেন'),
              Input(value: _given, number: true, allow: moneyChars, hint: 'যেমন ১০০০', style: ts(18, w: 600), lead: _taka(17), p: po(l: 10, r: 12, t: 11, b: 11), onChanged: (x) => setState(() => _given = x)),
              gapH(8),
              _quick(const [100, 200, 500, 1000, 2000, 5000], _given, 'sky', (x) => setState(() => _given = x)),
              if (g > 0 && v > 0)
                Padding(
                  padding: po(t: 10),
                  child: g < v
                      ? box(T('দেওয়া টাকা জমার চেয়ে ${tk(v - g)} কম', s: 14, w: 600, c: tone('rose', 700, 300)), bg: tint('rose'), r: 8, p: pd(12, 8))
                      : box(
                          dividedX([cell('দিলেন', g), cell('জমা', v, c: tone('emerald')), cell('ফেরত দিন', g - v, c: tone('sky', 700, 300), s: 18)]),
                          bg: C.lineA(.25),
                          r: 8,
                        ),
                ),
              gapH(8),
              T('দিলেন ও ফেরতের অঙ্ক রশিদে ছাপা থাকবে, পরেও দেখা যাবে।', s: 11, c: C.muted),
            ]),
            border: topLine(),
            p: po(l: 12, r: 12, t: 10, b: 12),
          ),
      ]),
      bd: C.line,
      r: 12,
    );
  }

  Widget _past(J x) {
    final amount = numOf(x['amount']), minus = amount < 0, moving = _moving?.$1 == idOf(x);
    final status = str(x['status']), ok = status.isEmpty || status == 'approved';
    return Padding(
      padding: pd(12, 10),
      child: hs([
        ex(vs([
          TR([sp(dateBn(x['date'], Df.dMLy)), if (!ok) sp('  (${status == 'pending' ? 'অনুমোদনের অপেক্ষায়' : 'বাতিল'})', s: 12, c: tw('amber', 600))], s: 14),
          T(
            joinParts([
              if (numOf(x['given']) > 0) 'দিলেন ${tk(x['given'])}, ফেরত ${tk(x['change'])}',
              if (truthy(x['holder'])) 'জমা: ${x['holder']}',
              x['note'],
              if (truthy(x['by']) && x['by'] != x['holder']) 'লিখেছেন ${x['by']}',
            ]),
            s: 12,
            c: C.muted,
            max: 2,
          ),
          if (moving)
            Padding(
              padding: po(t: 6),
              child: hs([
                ex(Combo(value: _moving!.$2, live: true, r: 8, p: pd(10, 6), hint: 'নতুন হাত', options: opts(cash!.people), onChange: (v, _) => setState(() => _moving = (idOf(x), v)))),
                Btn('রাখুন', s: 12, r: 8, p: pd(12, 7), onTap: _busy ? null : _move),
                Tap(onTap: () => setState(() => _moving = null), child: T('বাতিল', s: 12, c: C.muted)),
              ], gap: 6),
            ),
        ])),
        vs([
          T('${minus ? '−' : '+'}${tk(amount.abs())}', s: 14, w: 700, c: minus ? tw('rose', 600) : tone('emerald')),
          hs([
            if (api.receipt != null && ok) Tap(onTap: () => setState(() => _receiptFor = idOf(x)), child: T('রশিদ', s: 11, w: 600, c: C.brand)),
            if ((cash?.pick ?? false) && api.setHolder != null && !moving)
              Tap(onTap: () => setState(() => _moving = (idOf(x), str(x['holder']))), child: T('হাত বদল', s: 11, w: 600, c: C.muted)),
          ], gap: 8, min: true),
        ], gap: 4, x: CrossAxisAlignment.end),
      ], gap: 12),
    );
  }
}
