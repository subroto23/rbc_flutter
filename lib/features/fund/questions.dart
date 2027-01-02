import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/*
 * প্রশ্ন ও জবাব: যিনি হিসাব দেখেন তিনি নির্দিষ্ট লেনদেন, ফর্দের জিনিস, চাঁদার নাম বা হিসাবের কোনো অংশ নিয়ে
 * প্রশ্ন বা আপত্তি করেন, ম্যানেজার ও সহকারী জবাব দেন। প্রশ্নকারীর পরিচয় সার্ভার থেকেই আসে না।
 * অনুষ্ঠান শেষ বা হিসাব বন্ধ হলেও চলে, তাই এখানে scope.locked দেখা হয় না।
 */

const _types = {'question': 'প্রশ্ন', 'claim': 'আপত্তি'};
const _sections = {
  'all': 'পুরো হিসাব',
  'income': 'আয়',
  'expense': 'ব্যয়',
  'pledges': 'চাঁদা ও প্রণামী',
  'items': 'ফর্দ ও বাজেট',
  'cash': 'কার হাতে কত টাকা',
  'due': 'দোকানের বাকি',
  'advance': 'অগ্রিম',
  'plan': 'আয়োজন',
  'other': 'অন্য কিছু',
};

/// প্রসঙ্গ (নামটা সার্ভার নিজে আবার বসায়; এটা শুধু ফর্মে দেখানোর জন্য)
J aboutEntry(J e, String title) => {'type': 'entry', 'id': idOf(e), 'title': title, 'entryKind': e['kind'], 'amount': e['amount'], 'date': e['date']};
J aboutItem(J i) => {'type': 'item', 'id': idOf(i), 'title': i['name'], 'amount': i['budget']};
J aboutPledge(J p) => {'type': 'pledge', 'id': idOf(p), 'title': p['name'], 'amount': p['amount']};

String _label(J a) => switch (a['type']) {
      'section' => 'হিসাবের অংশ',
      'item' => 'ফর্দের জিনিস',
      'pledge' => 'ধার্য চাঁদা',
      _ => kinds[a['entryKind']]?.label ?? 'লেনদেন',
    };
String _money(J a) => a['type'] == 'section' || numOf(a['amount']) == 0 ? '' : '${a['type'] == 'item' ? 'বাজেট ' : a['type'] == 'pledge' ? 'ধার্য ' : ''}${taka(a['amount'])}';

/// কোন প্রসঙ্গে: প্রশ্নের উপরে সব সময় থাকে
class _About extends StatelessWidget {
  const _About(this.about, {this.onOpen});

  final J about;
  final ValueChanged<String>? onOpen;

  @override
  Widget build(BuildContext context) {
    final now = about['now'] is Map ? mapOf(about['now']) : null, gone = truthy(now?['gone']);
    return box(
      vs([
        T(joinParts([_label(about), dateBn(about['date'], Df.dMLy)]), s: 12, c: C.muted),
        gapH(2),
        hs([ex(T(str(about['title']), s: 15, lh: 22, w: 700)), if (_money(about).isNotEmpty) T(_money(about), s: 15, lh: 22, w: 700)], gap: 12, x: top),
        if (now != null)
          Padding(
            padding: po(t: 6),
            child: T(
              gone ? 'প্রশ্নের পর এটি হিসাব থেকে সরানো হয়েছে।' : 'প্রশ্নের পর বদলেছে, এখন: ${joinParts([str(now['title']), if (now['amount'] != null) taka(now['amount']), dateBn(now['date'])])}',
              s: 13,
              c: tone('amber', 800, 300),
            ),
          ),
        if (onOpen != null && about['type'] == 'entry' && !truthy(about['linked']) && !gone)
          Tap(onTap: () => onOpen!(str(about['id'])), child: Padding(padding: po(t: 6), child: T('লেনদেনটি দেখুন ›', s: 13, w: 600, c: C.brand))),
      ]),
      bg: C.lineA(.18),
      bd: C.line,
      r: 12,
      p: pd(14, 12),
    );
  }
}

/// নির্দিষ্ট লেনদেন খুঁজে বাছা
class _EntryPick extends StatefulWidget {
  const _EntryPick({required this.fund, required this.onPick});

  final String fund;
  final ValueChanged<J> onPick;

  @override
  State<_EntryPick> createState() => _EntryPickState();
}

class _EntryPickState extends State<_EntryPick> {
  String _q = '';
  List<J>? _rows;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final q = _q;
    List<J> rows;
    try {
      rows = maps((await FundApi.entries(widget.fund, {'q': q, 'status': 'approved', 'limit': 20}))['items']);
    } catch (_) {
      rows = [];
    }
    if (mounted && q == _q) setState(() => _rows = rows);
  }

  static String _title(J e) {
    final name = joinParts([str(e['category']), str(e['party'])]);
    if (name.isNotEmpty) return name;
    if (truthy(e['sourceLabel'])) return str(e['sourceLabel']);
    return e['kind'] == 'handover' ? '${e['holder']} → ${e['toHolder']}' : kinds[e['kind']]?.label ?? 'লেনদেন';
  }

  @override
  Widget build(BuildContext context) => vs([
        Input(
          value: _q,
          hint: 'নাম, খাত বা দোকান খুঁজুন',
          onChanged: (v) {
            setState(() => _q = v);
            _wait?.cancel();
            _wait = Timer(const Duration(milliseconds: 300), _load);
          },
        ),
        gapH(8),
        if (_rows == null)
          const Skel(h: 120, a: .4)
        else if (_rows!.isEmpty)
          const Empty('কিছু পাওয়া যায়নি।')
        else
          box(
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 224),
              child: SingleChildScrollView(
                child: divided([
                  for (final e in _rows!)
                    Tap(
                      onTap: () => widget.onPick(aboutEntry(e, _title(e))),
                      child: Padding(
                        padding: pd(14, 10),
                        child: hs([
                          ex(vs([T(_title(e), s: 14, w: 500, max: 1), T('${kinds[e['kind']]?.label ?? ''} · ${dateBn(e['date'])}', s: 12, c: C.muted)])),
                          T(taka(e['amount']), s: 14, w: 700),
                        ], gap: 12),
                      ),
                    ),
                ]),
              ),
            ),
            bd: C.line,
            r: 12,
            clip: true,
          ),
      ]);
}

/// প্রশ্নের ফর্ম। [about] দেওয়া থাকলে (লেনদেন বা জিনিস থেকে খোলা) প্রসঙ্গ আগে থেকেই বাছা।
class AskSheet extends StatefulWidget {
  const AskSheet({super.key, required this.scope, this.about, required this.onClose, required this.onSent});

  final FundScope scope;
  final J? about;
  final VoidCallback onClose;
  final ValueChanged<String> onSent;

  @override
  State<AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends State<AskSheet> {
  late J? _about = widget.about;
  String _kind = 'question', _mode = 'section', _text = '';
  bool _busy = false;

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      final q = await FundApi.ask(widget.scope.id, {'kind': _kind, 'about': {'type': _about!['type'], 'id': _about!['id']}, 'text': _text});
      notifySuccess('পাঠানো হয়েছে');
      widget.onSent(idOf(q));
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final about = _about, picked = about != null && about['type'] != 'section';
    return Sheet(
      onClose: widget.onClose,
      title: 'হিসাব নিয়ে জানতে চান',
      footer: Btn(_busy ? 'পাঠানো হচ্ছে…' : 'ম্যানেজারকে পাঠান', full: true, p: pd(24, 12), busy: _busy, onTap: about == null || _text.trim().length < 2 ? null : _send),
      child: vs([
        box(
          hs([
            Padding(padding: po(t: 2), child: Ic('lock', size: 17, c: C.brand)),
            ex(TR([
              b('আপনার নাম কেউ দেখবেন না,'),
              sp(' ম্যানেজারও না। লেখার ভেতরে নিজের পরিচয় দেবেন না।'),
              if (widget.scope.event['visibility'] == 'team') sp(' তবে এই হিসাব শুধু টিম দেখে, তাই কে লিখেছেন তা আন্দাজ করা সহজ।'),
            ], s: 14, lh: 22.75)),
          ], gap: 10, x: top),
          bg: C.brandA(.06),
          r: 12,
          p: pd(14, 12),
        ),
        gapH(12),
        const Lbl('কী নিয়ে'),
        if (picked) ...[
          _About(about),
          if (widget.about == null) Tap(onTap: () => setState(() => _about = null), child: Padding(padding: po(t: 6), child: T('অন্যটি বাছুন', s: 14, w: 600, c: C.brand))),
        ] else ...[
          Segments(
            value: _mode,
            full: true,
            s: 14,
            r: 12,
            pad: 4,
            p: pd(4, 8),
            options: const {'section': 'হিসাবের একটি অংশ', 'entry': 'নির্দিষ্ট লেনদেন'},
            onChange: (v) => setState(() {
              _mode = v;
              _about = null;
            }),
          ),
          gapH(12),
          if (_mode == 'section')
            Chips(value: str(about?['id']), options: _sections, onChange: (k) => setState(() => _about = {'type': 'section', 'id': k, 'title': _sections[k]}))
          else
            _EntryPick(fund: widget.scope.id, onPick: (a) => setState(() => _about = a)),
        ],
        gapH(12),
        const Lbl('কী বলতে চান'),
        Chips(value: _kind, options: const {'question': 'জানতে চাই', 'claim': 'আপত্তি আছে'}, onChange: (v) => setState(() => _kind = v)),
        gapH(12),
        Input(value: _text, lines: 4, maxLength: 1500, hint: _kind == 'claim' ? 'কোথায় ভুল মনে হচ্ছে, লিখুন' : 'যেমন: এই খরচের রশিদ আছে কি?', onChanged: (v) => setState(() => _text = v)),
      ]),
    );
  }
}

Widget _stateTag(Object? status) {
  final (text, hue) = switch (status) {
    'waiting' => ('জবাবের অপেক্ষায়', 'amber'),
    'answered' => ('জবাব দেওয়া হয়েছে', 'emerald'),
    _ => ('শেষ', ''),
  };
  return hue.isEmpty
      ? badge(text, bg: dl(tw('slate', 100), tw('slate', 500, .15)), c: dl(tw('slate', 600), tw('slate', 300)))
      : badge(text, bg: tint(hue), c: tone(hue, hue == 'amber' ? 800 : 700, 300));
}

/// একটি প্রশ্নের পুরো আলাপ
class _Thread extends StatefulWidget {
  const _Thread({super.key, required this.fund, required this.q, required this.onClose, required this.onChanged, required this.onOpenEntry});

  final String fund;
  final J q;
  final VoidCallback onClose;
  final ValueChanged<J> onChanged;
  final ValueChanged<String> onOpenEntry;

  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> {
  final _end = GlobalKey();
  String _text = '';
  bool _busy = false;

  J get q => widget.q;
  int _count(_Thread w) => maps(w.q['messages']).length;

  @override
  void initState() {
    super.initState();
    _toEnd();
    _seen();
  }

  @override
  void didUpdateWidget(_Thread old) {
    super.didUpdateWidget(old);
    if (_count(old) != _count(widget)) _toEnd();
    if (!truthy(old.q['unread'])) _seen();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _end.currentContext;
        if (c != null) Scrollable.ensureVisible(c, alignment: 1);
      });

  Future<void> _seen() async {
    if (!truthy(q['unread'])) return;
    try {
      widget.onChanged(await FundApi.editQuestion(widget.fund, idOf(q), {'seen': true}));
    } catch (_) {
      // পরের বার খুললে আবার জানানো হবে
    }
  }

  Future<void> _run(Future<J> Function() fn, {bool sent = false}) async {
    setState(() => _busy = true);
    try {
      final next = await fn();
      if (sent && mounted) setState(() => _text = '');
      widget.onChanged(next);
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _close() async {
    if (await confirmAction(title: 'উত্তর পেয়েছেন?', text: 'প্রশ্নটি শেষ হিসেবে থাকবে। পরে আবার লিখলে নতুন করে খুলবে।', confirmText: 'হ্যাঁ, শেষ করুন', danger: false)) {
      await _run(() => FundApi.editQuestion(widget.fund, idOf(q), {'closed': true}));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mine = truthy(q['mine']), status = q['status'], type = _types[q['kind']] ?? 'প্রশ্ন';
    return Sheet(
      onClose: widget.onClose,
      title: mine ? 'আমার $type' : type,
      footer: !mine && status == 'closed'
          ? null
          : vs([
              hs([
                ex(Input(value: _text, lines: 2, maxLength: 1500, hint: mine ? 'আরও কিছু লিখুন' : 'জবাব লিখুন', onChanged: (v) => setState(() => _text = v))),
                Btn(_busy ? '…' : 'পাঠান', p: pd(20, 12), busy: _busy, onTap: _text.trim().length < 2 ? null : () => _run(() => FundApi.replyQuestion(widget.fund, idOf(q), _text), sent: true)),
              ], gap: 8, x: CrossAxisAlignment.end),
              if (mine && status == 'answered') Tap(onTap: _busy ? null : _close, child: Padding(padding: po(t: 10), child: T('✓ উত্তর পেয়েছি, শেষ করুন', s: 14, w: 600, c: tone('emerald', 700, 300)))),
              if (!mine) Padding(padding: po(t: 8), child: T('জবাবের সাথে আপনার নাম দেখানো হবে।', s: 12, c: C.muted)),
            ]),
      child: vs([
        _About(mapOf(q['about']), onOpen: widget.onOpenEntry),
        gapH(4),
        for (final m in maps(q['messages'])) _message(m, mine),
        Padding(
          key: _end,
          padding: po(t: 12),
          child: T(status == 'waiting' ? 'জবাবের অপেক্ষায়' : status == 'closed' ? 'প্রশ্নকারী উত্তর পেয়ে এটি শেষ করেছেন' : '', s: 12, c: C.muted, align: TextAlign.center),
        ),
      ]),
    );
  }

  Widget _message(J m, bool mine) {
    final team = m['side'] == 'team', own = mine ? !team : team, by = mapOf(m['by']);
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: .88,
        child: Padding(
          padding: po(t: 12),
          child: vs([
            T(team ? '${by['name']} · ${by['role']}' : mine ? 'আপনি (নাম গোপন)' : 'নাম গোপন', s: 12, c: C.muted),
            gapH(4),
            box(T(str(m['text']), s: 15, lh: 24), bg: team ? C.brandA(.09) : C.lineA(.45), r: 12, p: pd(14, 10)),
            gapH(4),
            T(dateBn(m['at'], Df.dmt), s: 11, c: C.muted),
          ], x: own ? CrossAxisAlignment.end : CrossAxisAlignment.start),
        ),
      ),
    );
  }
}

/// ট্যাব: টিম সব প্রশ্ন দেখে ও জবাব দেয়; অন্যরা নিজের প্রশ্ন ও জবাব দেখেন।
class QuestionsTab extends StatefulWidget {
  const QuestionsTab({super.key, required this.scope, required this.tick, required this.openId, required this.onOpened, required this.onOpenEntry, required this.onChanged});

  final FundScope scope;
  final int tick;

  /// সবে পাঠানো প্রশ্ন, সাথে সাথে খোলে
  final String? openId;
  final VoidCallback onOpened, onChanged;
  final ValueChanged<String> onOpenEntry;

  @override
  State<QuestionsTab> createState() => _QuestionsTabState();
}

class _QuestionsTabState extends State<QuestionsTab> {
  J? _res;
  Object? _error;
  String? _open;
  String _filter = 'all';
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _take();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused && (ModalRoute.of(context)?.isCurrent ?? true)) _load();
    });
  }

  @override
  void didUpdateWidget(QuestionsTab old) {
    super.didUpdateWidget(old);
    _take();
    if (old.tick != widget.tick || (widget.openId != null && old.openId != widget.openId)) _load();
  }

  void _take() {
    if (widget.openId == null) return;
    _open = widget.openId;
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onOpened());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await FundApi.questions(widget.scope.id);
      if (mounted) setState(() => _res = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _changed(J q) {
    if (!mounted) return;
    setState(() => _res = {..._res!, 'items': [for (final x in maps(_res!['items'])) idOf(x) == idOf(q) ? q : x]});
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final res = _res;
    if (res == null) return _error == null ? const Skel(h: 192) : Empty(errText(_error!));
    final team = truthy(res['team']), items = maps(res['items']);
    final waiting = items.where((q) => q['status'] == 'waiting').length;
    final rows = [
      for (final q in items)
        if (!team || _filter == 'all' || (_filter == 'mine' ? truthy(q['mine']) : q['status'] == 'waiting')) q,
    ];
    final cur = items.where((q) => idOf(q) == _open).firstOrNull;
    return vs([
      box(
        vs([
          T(team ? 'হিসাব নিয়ে আসা প্রশ্ন' : 'হিসাবের কিছু বুঝতে পারছেন না?', w: 700),
          gapH(2),
          T(team ? 'কে প্রশ্ন করেছেন তা কাউকে দেখানো হয় না। জবাব দেখবেন প্রশ্নকারী ও টিম।' : 'যেকোনো আয়, খরচ বা হিসাবের অংশ নিয়ে ম্যানেজারকে প্রশ্ন করুন। আপনার নাম কেউ দেখবেন না।', s: 14, lh: 22.75, c: C.muted),
          gapH(12),
          team ? Btn.soft('প্রশ্ন করুন', icon: 'chat', r: 8, full: true, onTap: () => widget.scope.ask(null)) : Btn('প্রশ্ন করুন', icon: 'chat', r: 8, full: true, p: pd(24, 12), onTap: () => widget.scope.ask(null)),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 12,
        p: pa(16),
      ),
      if (team && items.isNotEmpty) Chips(value: _filter, options: {'all': 'সব', 'waiting': 'জবাব বাকি ${bn(waiting)}', 'mine': 'আমার প্রশ্ন'}, onChange: (v) => setState(() => _filter = v)),
      if (rows.isEmpty)
        Empty(items.isNotEmpty ? 'এখানে কিছু নেই।' : team ? 'এখনো কেউ প্রশ্ন করেননি।' : 'আপনি এখনো কোনো প্রশ্ন করেননি। কোনো লেনদেন খুলেও “প্রশ্ন করুন” চাপতে পারেন।')
      else
        box(divided([for (final q in rows) _row(q, team)]), bg: C.surface, bd: C.line, r: 12, clip: true),
      if (cur != null)
        _Thread(
          key: ValueKey(_open),
          fund: widget.scope.id,
          q: cur,
          onClose: () => setState(() => _open = null),
          onChanged: _changed,
          onOpenEntry: (id) {
            setState(() => _open = null);
            widget.onOpenEntry(id);
          },
        ),
    ], gap: 12);
  }

  Widget _row(J q, bool team) {
    final last = maps(q['messages']).last, about = mapOf(q['about']);
    return Tap(
      onTap: () => setState(() => _open = idOf(q)),
      child: Padding(
        padding: pd(16, 14),
        child: vs([
          hs([
            T('${_types[q['kind']] ?? 'প্রশ্ন'}${team && truthy(q['mine']) ? ' (আমার)' : ''}', s: 12, w: 600, c: q['kind'] == 'claim' ? tone('rose', 700, 300) : C.brand),
            ex(T(dateBn(q['updatedAt'], Df.dmt), s: 12, c: C.muted, max: 1)),
            if (truthy(q['unread'])) pill('নতুন জবাব', s: 11, bg: tw('rose', 500), c: Colors.white, p: pd(8)),
            _stateTag(q['status']),
          ], gap: 8),
          gapH(6),
          hs([ex(T(str(about['title']), s: 15, lh: 22, w: 700, max: 1)), T(_money(about), s: 14, w: 600)], gap: 12),
          gapH(2),
          T('${last['side'] == 'team' ? '${mapOf(last['by'])['name']}: ' : ''}${last['text']}', s: 14, c: C.muted, max: 2),
        ]),
      ),
    );
  }
}
