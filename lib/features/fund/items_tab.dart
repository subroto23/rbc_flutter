import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/questions.dart';
import 'package:rbc_flutter_professional/features/fund/history.dart';
import 'package:rbc_flutter_professional/features/fund/ready_lists.dart';

const _general = 'সাধারণ';
bool _same(Object? a, Object? b) => str(a).trim().toLowerCase() == str(b).trim().toLowerCase();
bool _bought(J i) => truthy(i['done']) || numOf(i['payments']) > 0;
String _groupOf(J i) => truthy(i['group']) ? str(i['group']) : _general;

/*
 * ফর্দ = বাজারের তালিকা: কয়টা কেনা হলো, কত খরচ হলো; গোল ঘরে এক চাপ = কেনা হয়েছে;
 * জিনিসে চাপলে কত লাগবে, বাজেট, কবে কে কত টাকায় কিনলেন।
 */
class ItemsTab extends StatefulWidget {
  const ItemsTab({super.key, required this.scope, required this.scroll});

  final FundScope scope;
  final ScrollController scroll;

  @override
  State<ItemsTab> createState() => ItemsTabState();
}

class ItemsTabState extends State<ItemsTab> {
  String? _open;
  String? _adding; // যে দলে যোগ হচ্ছে ('' = বাছা হয়নি)
  String? _renaming;
  bool _ready = false, _searching = false;
  String _view = 'all', _q = '', _busyId = '';
  final _pinned = GlobalKey();
  final _groupKeys = <String, GlobalKey>{};

  FundScope get _scope => widget.scope;
  List<J> get _items => maps(_scope.data['items']);
  bool get _canWrite => _scope.member && (_scope.event['status'] != 'closed' || _scope.manager);

  void add([String group = '']) => setState(() => _adding = group);

  Future<void> _toggle(J i) async {
    // খরচ লেখা আছে মানেই কেনা; বিস্তারিত দেখানো
    if (numOf(i['payments']) > 0 && !truthy(i['done'])) return setState(() => _open = idOf(i));
    setState(() => _busyId = idOf(i));
    try {
      await FundApi.editItem(_scope.id, idOf(i), {'done': !truthy(i['done'])});
      await _scope.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busyId = '');
    }
  }

  /// দলের শিরোনাম আটকে থাকা বারের ঠিক নিচে আনে
  void _jump(String group) {
    final target = _groupKeys[group]?.currentContext?.findRenderObject(), bar = _pinned.currentContext?.findRenderObject();
    if (target is! RenderBox || bar is! RenderBox) return;
    final view = RenderAbstractViewport.of(target) as RenderBox;
    final top = view.localToGlobal(Offset.zero).dy + bar.size.height + 8;
    final p = widget.scroll.position;
    p.animateTo((p.pixels + target.localToGlobal(Offset.zero).dy - top).clamp(0, p.maxScrollExtent), duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final sheets = [
      if (_open != null && items.any((x) => idOf(x) == _open))
        _ItemSheet(
          key: ValueKey(_open),
          scope: _scope,
          item: items.firstWhere((x) => idOf(x) == _open),
          canWrite: _canWrite,
          groups: {for (final i in items) _groupOf(i)},
          onClose: () => setState(() => _open = null),
          onSpend: (i) {
            setState(() => _open = null);
            _scope.openEntry(preset: {'kind': 'expense', 'itemId': idOf(i)});
          },
        ),
      if (_adding != null) _AddSheet(scope: _scope, items: items, startGroup: _adding!, onClose: () => setState(() => _adding = null)),
      if (_ready) ReadyLists(id: _scope.id, items: items, canWrite: _canWrite, onClose: () => setState(() => _ready = false), onSaved: _scope.reload),
      if (_renaming != null) _RenameGroup(scope: _scope, from: _renaming!, groups: {for (final i in items) _groupOf(i)}, onClose: () => setState(() => _renaming = null)),
    ];
    if (items.isEmpty) return SliverToBoxAdapter(child: Stack(children: [_empty(), ...sheets]));

    final bought = items.where(_bought).length;
    final words = _q.trim().toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final groups = <String, List<J>>{};
    for (final i in items) {
      if (_view != 'all' && (_view == 'left') == _bought(i)) continue;
      if (!words.every('${i['name']} ${str(i['group'])}'.toLowerCase().contains)) continue;
      (groups[_groupOf(i)] ??= []).add(i);
    }
    return SliverMainAxisGroup(slivers: [
      SliverToBoxAdapter(child: Padding(padding: po(b: 12), child: _glance(items, bought))),
      PinnedHeaderSliver(child: _bar(items.length, bought, groups)),
      SliverToBoxAdapter(
        child: vs([
          gapH(12),
          if (groups.isEmpty)
            Padding(
              padding: pd(0, 40),
              child: T(_view == 'done' ? 'এখনো কিছু কেনা হয়নি।' : _view == 'left' ? 'সব কেনা হয়ে গেছে।' : 'কিছু মেলেনি।', s: 14, c: C.muted, align: TextAlign.center),
            ),
          for (final g in groups.entries) _section(g.key, g.value, items),
          ...sheets,
        ], gap: 12),
      ),
    ]);
  }

  Widget _empty() => box(
        vs([
          iconBox('list', size: 64, icon_: 28, r: 16, bg: tint('amber'), c: tw('amber', 600)),
          gapH(16),
          const T('ফর্দ এখনো খালি', s: 18, w: 700),
          gapH(6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: T('অনুষ্ঠানে কী কী কিনতে হবে, তার তালিকা। সাজেশনে ট্যাপ করেই যোগ করা যায়, টাইপ করতে হয় না।', s: 14, lh: 22.75, c: C.muted, align: TextAlign.center),
          ),
          gapH(20),
          wr([
            if (_canWrite) Btn('জিনিস যোগ করুন', icon: 'plus', iconSize: 18, onTap: add),
            readyListButton(() => setState(() => _ready = true)),
          ], gap: 8, m: WrapAlignment.center),
          gapH(12),
          T('তৈরি তালিকায় দুর্গা, কালী, শিব, সরস্বতী, বাস্তু পূজা, বনভোজন, সাংস্কৃতিক অনুষ্ঠান বা খেলাধুলায় কী কী লাগে দেখা, ছবি/PDF নামানো আর এক চাপে পুরো তালিকা ফর্দে যোগ করা যায়।',
              s: 12, lh: 19.5, c: C.muted, align: TextAlign.center),
        ], x: CrossAxisAlignment.center),
        w: double.infinity,
        bg: C.surface,
        bd: C.line,
        r: 16,
        p: pd(24, 48),
      );

  Widget _glance(List<J> items, int bought) {
    final budget = items.fold(0.0, (a, i) => a + numOf(i['budget'])), spent = items.fold(0.0, (a, i) => a + numOf(i['spent']));
    final part = bought / items.length;
    return box(
      vs([
        hs([
          SizedBox.square(
            dimension: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.square(
                  dimension: 52,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: part),
                    duration: const Duration(milliseconds: 700),
                    builder: (_, v, __) => CircularProgressIndicator(value: v, strokeWidth: 7, strokeCap: StrokeCap.round, color: tw('emerald', 500), backgroundColor: C.line),
                  ),
                ),
                T('${bn((part * 100).round())}%', s: 14, w: 700),
              ],
            ),
          ),
          ex(vs([
            T(bought == items.length ? 'সব কেনা হয়ে গেছে' : '${bn(items.length - bought)}টি কেনা বাকি', s: 18, lh: 22.5, w: 700),
            gapH(2),
            T('মোট ${bn(items.length)}টি জিনিস · ${bn(bought)}টি কেনা হয়েছে', s: 14, c: C.muted),
            gapH(6),
            TR([sp('খরচ '), b(taka(spent)), if (budget > 0) sp(' / বাজেট ${taka(budget)}', c: C.muted)], s: 14),
          ])),
        ], gap: 16),
        if (budget > 0) Padding(padding: po(t: 12), child: Bar(spent, budget, over: spent > budget)),
        gapH(16),
        readyListButton(() => setState(() => _ready = true), full: true),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      p: pa(16),
    );
  }

  Widget _bar(int total, int bought, Map<String, List<J>> groups) => box(
        key: _pinned,
        vs([
          hs([
            ex(Segments(
              value: _view,
              onChange: (v) => setState(() => _view = v),
              options: {'all': 'সব ${bn(total)}', 'left': 'বাকি ${bn(total - bought)}', 'done': 'কেনা ${bn(bought)}'},
              full: true,
              s: 14,
              r: 12,
              pad: 4,
              p: pd(0, 8),
            )),
            Tap(
              onTap: () => setState(() {
                _searching = !_searching;
                _q = '';
              }),
              label: 'খুঁজুন',
              child: iconBox(_searching ? 'close' : 'search', size: 44, bd: _searching ? C.brand : C.line, bg: _searching ? C.brandA(.08) : C.surface, c: _searching ? C.brand : C.muted),
            ),
          ], gap: 8),
          if (_searching) Input(value: _q, autofocus: true, hint: 'জিনিসের নাম লিখুন', p: pd(16, 9), onChanged: (v) => setState(() => _q = v)),
          if (!_searching && groups.length > 1)
            hScroll([
              for (final g in groups.entries)
                Tap(
                  onTap: () => _jump(g.key),
                  child: box(TR([sp('${g.key} '), sp(bn(g.value.length), c: C.muted)], s: 12.5, w: 500), bd: C.line, bg: C.surface, r: 99, p: pd(12, 4)),
                ),
            ]),
        ], gap: 8),
        bg: C.surface2.withValues(alpha: .97),
        border: bottomLine(C.lineA(.6)),
        p: pd(0, 8),
      );

  Widget _section(String g, List<J> list, List<J> items) {
    final all = items.where((i) => _groupOf(i) == g);
    final got = all.where(_bought).length, full = got == all.length;
    // প্রতিটি দলে বাকিগুলো আগে, কেনাগুলো নিচে
    final rows = [...list.where((i) => !_bought(i)), ...list.where(_bought)];
    return box(
      key: _groupKeys[g] ??= GlobalKey(),
      vs([
        Padding(
          padding: po(l: 16, r: 16, t: 14, b: 4),
          child: hs([
            ex(T(g, s: 15, w: 700, max: 1)),
            pill('${bn(got)}/${bn(all.length)}', bg: full ? tint('emerald', 100, .15) : C.lineA(.6), c: full ? tone('emerald', 700, 300) : C.muted, p: pd(8, 2)),
            if (_scope.manager && _canWrite) IconBtn(onTap: () => setState(() => _renaming = g), icon: 'edit', iconSize: 14, size: 32, label: '$g: দলের নাম বদলান'),
          ], gap: 8),
        ),
        for (final i in rows) _row(i),
        if (_canWrite)
          Tap(
            onTap: () => add(g),
            child: Padding(
              padding: pd(16, 12),
              child: hs([
                Dashed(r: 12, w: 2, c: C.brand, child: SizedBox.square(dimension: 24, child: Center(child: T('+', s: 12, lh: 14, c: C.brand)))),
                T('এই দলে যোগ করুন', s: 14, w: 600, c: C.brand),
              ], gap: 12),
            ),
          ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      clip: true,
    );
  }

  Widget _row(J i) {
    final done = _bought(i), busy = _busyId == idOf(i);
    final budget = numOf(i['budget']), spent = numOf(i['spent']), pays = numOf(i['payments']);
    final sub = joinParts([
      if (i['unit'] == lumpUnit) 'চুক্তি · শুধু টাকায়' else if (i['qty'] != null) '${bn(i['qty'])} ${str(i['unit'])}'.trim(),
      if (pays > 0) '${bn(pays)} বার কেনা' else if (budget > 0) 'বাজেট ${taka(budget)}',
    ]);
    void open() => setState(() => _open = idOf(i));
    return Padding(
      padding: po(l: 6, r: 12),
      child: hs([
        Tap(
          onTap: busy ? null : (_canWrite ? () => _toggle(i) : open),
          label: done ? '${i['name']}: কেনা হয়েছে' : '${i['name']}: কেনা হয়েছে চিহ্ন দিন',
          child: SizedBox.square(
            dimension: 48,
            child: Center(
              child: busy
                  ? const Spin(size: 24)
                  : box(done ? const Center(child: Ic('check', size: 15, c: Colors.white, stroke: 2.6)) : null, w: 28, h: 28, r: 99, bg: done ? tw('emerald', 500) : null, bd: done ? tw('emerald', 500) : C.line, bw: 2),
            ),
          ),
        ),
        ex(Tap(
          onTap: open,
          child: box(
            hs([
              ex(vs([
                T(str(i['name']), s: 15, w: done ? 400 : 500, c: done ? C.muted : null, max: 1),
                if (sub.isNotEmpty) T(sub, s: 12, c: C.muted, max: 1),
                if (budget > 0) Padding(padding: po(t: 6), child: SizedBox(width: 160, child: Bar(spent, budget, h: 4, over: truthy(i['over']), c: tw('emerald', 500)))),
              ], x: left)),
              if (spent > 0) T(taka(spent), s: 14, w: 600, c: truthy(i['over']) ? tw('rose', 600) : null),
              T('›', c: C.muted),
            ], gap: 12),
            border: bottomLine(C.lineA(.7)),
            p: pd(0, 12),
          ),
        )),
      ]),
    );
  }
}

/* =====================================================================
 * যোগ করা: দল বাছুন → সাজেশনে ট্যাপ বা নাম লিখুন → "ফর্দে যোগ করুন"
 * ===================================================================== */
class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.scope, required this.items, required this.startGroup, required this.onClose});

  final FundScope scope;
  final List<J> items;
  final String startGroup;
  final VoidCallback onClose;

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _extra = <String>[], _picked = <J>[];
  late String _group = widget.startGroup;
  String _text = '';
  String? _newGroup;
  bool _tidy = false, _busy = false;
  final _focus = FocusNode();

  Catalog get _cat => Catalog.instance;

  @override
  void initState() {
    super.initState();
    _cat
      ..addListener(_redraw)
      ..ensure();
  }

  @override
  void dispose() {
    _cat.removeListener(_redraw);
    _focus.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  List<String> get _groups => {
        if (widget.startGroup.isNotEmpty) widget.startGroup,
        ..._extra,
        for (final i in widget.items) _groupOf(i),
        for (final s in _cat.items) _groupOf(s),
      }.toList();

  String get _t => _text.trim();
  bool _have(Object? name) => widget.items.any((i) => _same(i['name'], name));
  bool _isPicked(Object? name) => _picked.any((p) => _same(p['name'], name));
  String _unit(J s) => truthy(s['unit']) ? str(s['unit']) : _cat.guessUnit(str(s['name']));

  void _toggle(J s) {
    if (_have(s['name'])) return;
    setState(() {
      if (_isPicked(s['name'])) {
        _picked.removeWhere((p) => _same(p['name'], s['name']));
      } else {
        _picked.add({'name': s['name'], 'group': _t.isNotEmpty && truthy(s['group']) ? s['group'] : _group, 'unit': _unit(s), if (truthy(s['_id'])) 'catalogId': s['_id']});
      }
      // খুঁজে বাছলে লেখা মুছে যায়, যাতে আধা-লেখা নামটা আলাদা জিনিস হয়ে না থাকে
      if (_t.isNotEmpty) {
        _focus.unfocus();
        _text = '';
      }
    });
  }

  void _addTyped() {
    final t = _t;
    if (t.isEmpty) return;
    if (_have(t)) {
      notifyError('“$t” ফর্দে আগে থেকেই আছে');
      return;
    }
    final match = _cat.items.where((s) => _same(s['name'], t)).firstOrNull;
    setState(() {
      if (!_isPicked(t)) {
        _picked.add(match != null
            ? {'name': match['name'], 'group': _groupOf(match), 'unit': _unit(match), 'catalogId': match['_id']}
            : {'name': t, 'group': _group, 'unit': _cat.guessUnit(t), 'custom': true});
      }
      _text = '';
    });
    _focus.requestFocus();
  }

  void _putGroup(String name) {
    final g = name.trim();
    if (g.isEmpty) return;
    final old = _groups.where((x) => _same(x, g)).firstOrNull;
    if (old == null) _extra.add(g);
    _group = old ?? g;
  }

  Future<void> _removeSuggestion(J s) async {
    if (!await confirmAction(title: '“${s['name']}” সাজেশন থেকে সরাবেন?', text: 'কোনো ফর্দ থেকে মুছবে না, শুধু সাজেশনে আর দেখাবে না।', confirmText: 'সরান')) return;
    try {
      await FundApi.catalogRemove(idOf(s));
      _cat.reload();
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      // বাজেট ঐচ্ছিক: না লিখলে ০। নিজে লেখা নতুন নামই শুধু তৈরি ফর্দে জমে।
      List<J> rows(bool custom) => [
            for (final (k, p) in _picked.indexed)
              if (truthy(p['custom']) == custom)
                {'name': p['name'], 'group': truthy(p['group']) ? p['group'] : _general, 'unit': str(p['unit']), 'budget': numOf(p['budget']), if (p['catalogId'] != null) 'catalogId': p['catalogId'], 'order': now + k},
          ];
      final mine = rows(true), rest = rows(false);
      var added = 0;
      if (mine.isNotEmpty) added += (await FundApi.addItems(widget.scope.id, mine)).length;
      if (rest.isNotEmpty) added += (await FundApi.addItems(widget.scope.id, rest, {'saveToCatalog': false})).length;
      notifySuccess('${bn(added)}টি জিনিস ফর্দে যোগ হয়েছে');
      if (mine.isNotEmpty) _cat.reload();
      widget.scope.reload();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups, t = _t, loaded = _cat.data != null;
    if (_group.isEmpty && groups.isNotEmpty) _group = groups.first;
    final seen = <String>{};
    final pool = [
      for (final s in _cat.items)
        if (t.isNotEmpty ? str(s['name']).toLowerCase().contains(t.toLowerCase()) : _groupOf(s) == _group)
          if (seen.add(str(s['name']))) s,
    ];
    final exact = t.isNotEmpty && (_cat.items.any((s) => _same(s['name'], t)) || _have(t) || _isPicked(t));
    final free = [for (final s in pool) if (!_have(s['name']) && !_isPicked(s['name'])) s];

    return Sheet(
      wide: true,
      onClose: widget.onClose,
      title: 'ফর্দে যোগ করুন',
      head: Input(
        value: _text,
        focus: _focus,
        hint: 'কী লাগবে? খুঁজুন বা নাম লিখুন',
        style: ts(15, lh: 24),
        onChanged: (v) => setState(() => _text = v),
        onSubmit: (_) => _addTyped(),
        p: po(l: 10, r: 8, t: 12, b: 12),
        lead: Padding(padding: po(l: 14), child: Ic('search', c: C.muted)),
        trail: t.isEmpty ? null : Padding(padding: po(r: 6), child: Tap(onTap: _addTyped, child: box(const T('যোগ', s: 14, w: 600, c: Colors.white), bg: C.solid, r: 8, p: pd(12, 6)))),
      ),
      footer: vs([
        if (_picked.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 152),
            child: SingleChildScrollView(child: vs([for (final p in _picked) _pickedRow(p)], gap: 4)),
          ),
        if (_picked.isNotEmpty) gapH(10),
        Btn(
          _busy ? 'যোগ হচ্ছে…' : _picked.isEmpty ? 'নিচ থেকে বাছুন বা নাম লিখুন' : '${bn(_picked.length)}টি জিনিস ফর্দে যোগ করুন',
          s: 15,
          full: true,
          p: pd(24, 12),
          onTap: _busy || _picked.isEmpty ? null : _save,
        ),
      ]),
      child: vs([
        if (t.isEmpty) ...[
          T('কোন দলে', s: 12, w: 600, c: C.muted),
          gapH(8),
          hScroll([
            for (final g in groups)
              Tap(
                onTap: () => setState(() => _group = g),
                child: box(T(g, s: 14, w: 600, c: g == _group ? Colors.white : null), bg: g == _group ? C.solid : C.surface, bd: g == _group ? C.solid : C.line, r: 99, p: pd(16, 8)),
              ),
            if (_newGroup == null)
              Tap(onTap: () => setState(() => _newGroup = ''), child: Dashed(r: 99, p: pd(16, 9), child: T('+ নতুন দল', s: 14, w: 600, c: C.muted)))
            else
              hs([
                SizedBox(
                  width: 144,
                  child: Input(value: _newGroup!, autofocus: true, hint: 'দলের নাম', r: 99, style: ts(14), p: pd(14, 8), onChanged: (v) => _newGroup = v, onSubmit: (_) => _makeGroup()),
                ),
                Tap(onTap: _makeGroup, child: box(const T('ঠিক', s: 14, w: 600, c: Colors.white), bg: C.solid, r: 99, p: pd(12, 6))),
              ], gap: 4, min: true),
          ], gap: 8),
          gapH(20),
        ],
        hs([
          ex(T(t.isNotEmpty ? 'মিলছে' : 'ট্যাপ করে বাছুন', s: 12, w: 600, c: C.muted)),
          if (t.isEmpty && !_tidy && free.length > 1)
            Tap(
              onTap: () => setState(() {
                for (final s in free) {
                  _picked.add({'name': s['name'], 'group': _group, 'unit': _unit(s), 'catalogId': s['_id']});
                }
              }),
              child: T('এই দলের সব (${bn(free.length)}) বাছুন', s: 12, w: 600, c: C.brand, deco: TextDecoration.underline),
            ),
          if (truthy(_cat.can['edit']) && t.isEmpty)
            Tap(onTap: () => setState(() => _tidy = !_tidy), child: T(_tidy ? 'সাজানো শেষ' : 'সাজেশন সাজান', s: 12, w: 600, c: C.muted, deco: TextDecoration.underline)),
        ], gap: 12),
        gapH(8),
        if (!loaded)
          _cat.error != null
              ? vs([T(errText(_cat.error!), s: 14, c: tw('rose', 600)), gapH(8), Btn.soft('আবার চেষ্টা', onTap: _cat.reload)], x: left)
              : wr([for (final w in const [70.0, 90.0, 60.0, 110.0, 80.0, 95.0]) Skel(h: 40, w: w, r: 99)], gap: 8)
        else
          wr([
            for (final s in pool)
              if (!_tidy || truthy(s['_id'])) _tidy ? _tidyChip(s) : _suggestChip(s),
            if (t.isEmpty && !_tidy)
              for (final p in _picked)
                if (truthy(p['custom']) && p['group'] == _group)
                  Tap(onTap: () => setState(() => _picked.remove(p)), child: box(T('✓ ${p['name']}', s: 14, w: 600, c: Colors.white), bg: C.solid, bd: C.solid, r: 99, p: pd(14, 8))),
            if (pool.isEmpty && t.isEmpty) T('এই দলে এখনো কোনো সাজেশন নেই। ওপরে নাম লিখে যোগ করুন।', s: 14, c: C.muted),
          ], gap: 8),
        if (t.isNotEmpty && !exact) Padding(padding: po(t: 12), child: _newItem(t, groups)),
        if (t.isNotEmpty && _have(t)) Padding(padding: po(t: 12), child: T('“$t” ফর্দে আগে থেকেই আছে।', s: 14, c: tone('amber', 700, 300))),
        gapH(24),
        T('একক নিজে থেকে বসে (যেমন ডাব নারকেল → টি, ময়দা → কেজি); নিচের তালিকায় বদলানো যায়। বাজেট চাইলে এখনই লিখুন, না লিখলে ০ থাকে; পরে জিনিসটিতে চাপ দিয়েও লেখা যায়। নতুন লেখা নাম পরের বার সাজেশনে নিজে থেকেই আসবে।',
            s: 12, lh: 19.5, c: C.muted),
      ]),
    );
  }

  void _makeGroup() => setState(() {
        _putGroup(_newGroup ?? '');
        _newGroup = null;
      });

  Widget _pickedRow(J p) => box(
        hs([
          ex(T(str(p['name']), s: 14, w: 500, max: 1)),
          SizedBox(
            width: 96,
            child: Pick(
              free: true,
              value: str(p['unit']),
              hint: 'একক',
              r: 8,
              p: pd(8, 4),
              style: ts(14),
              minMenu: 150,
              onChange: (v) => setState(() => p['unit'] = v.trim()),
              options: [const Opt('একক নেই', value: ''), ...opts({if (truthy(p['unit'])) str(p['unit']), ...unitOptions})],
            ),
          ),
          SizedBox(
            width: 96,
            child: Input(value: str(p['budget']), number: true, allow: moneyChars, hint: 'বাজেট ৳০', r: 8, p: pd(8, 5), style: ts(14), onChanged: (v) => setState(() => p['budget'] = v)),
          ),
          IconBtn(onTap: () => setState(() => _picked.remove(p)), size: 32, label: '${p['name']} বাদ দিন', child: Ic('close', size: 15, c: C.muted)),
        ], gap: 8),
        bg: C.brandA(.08),
        r: 12,
        p: po(l: 12, r: 4, t: 4, b: 4),
      );

  Widget _tidyChip(J s) => Tap(
        onTap: () => _removeSuggestion(s),
        child: box(T('${s['name']}  ✕', s: 14, c: tone('rose', 700, 300)), bg: tint('rose'), bd: dl(tw('rose', 200), tw('rose', 500, .3)), r: 99, p: pd(14, 8)),
      );

  Widget _suggestChip(J s) {
    final inFund = _have(s['name']), on = _isPicked(s['name']);
    final c = inFund ? C.muted : on ? Colors.white : C.ink;
    return Tap(
      onTap: inFund ? null : () => _toggle(s),
      child: box(
        TR([
          sp('${inFund || on ? '✓' : '+'}  ${s['name']}'),
          if (inFund) sp('  (আছে)', s: 12),
          if (_t.isNotEmpty && _groupOf(s) != _group && !inFund) sp('  · ${_groupOf(s)}', s: 12, c: on ? Colors.white70 : C.muted),
        ], s: 14, w: on ? 600 : 400, c: c),
        bg: inFund ? C.lineA(.4) : on ? C.solid : C.surface,
        bd: inFund ? Colors.transparent : on ? C.solid : C.line,
        r: 99,
        p: pd(14, 8),
      ),
    );
  }

  Widget _newItem(String t, List<String> groups) => Dashed(
        r: 12,
        w: 2,
        c: C.brandA(.5),
        p: pa(12),
        child: vs([
          Tap(
            onTap: _addTyped,
            child: hs([
              box(Center(child: T('+', s: 18, w: 700, c: C.brand)), w: 36, h: 36, r: 99, bg: C.brandA(.12)),
              ex(T('“$t” নতুন জিনিস হিসেবে যোগ', w: 700, max: 1)),
            ], gap: 12),
          ),
          gapH(10),
          field('কোন দলে রাখবেন (আগের দল বাছুন বা নতুন নাম লিখুন)', Combo(value: _group, hint: 'দল', options: opts(groups), onChange: (v, _) => setState(() => _putGroup(v)))),
        ]),
      );
}

/* ---------------- একটি জিনিস: বিস্তারিত ---------------- */
class _ItemSheet extends StatefulWidget {
  const _ItemSheet({super.key, required this.scope, required this.item, required this.canWrite, required this.groups, required this.onClose, required this.onSpend});

  final FundScope scope;
  final J item;
  final bool canWrite;
  final Set<String> groups;
  final VoidCallback onClose;
  final ValueChanged<J> onSpend;

  @override
  State<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends State<_ItemSheet> {
  J f = {};
  bool _editing = false, _busy = false, _history = false;
  List<J>? _buys;

  J get item => widget.item;
  String get _id => idOf(item);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_ItemSheet old) {
    super.didUpdateWidget(old);
    if (old.item['spent'] != item['spent']) _load();
  }

  Future<void> _load() async {
    List<J> list;
    try {
      list = maps((await FundApi.entries(widget.scope.id, {'itemId': _id, 'limit': 200}))['items']);
    } catch (_) {
      list = [];
    }
    if (mounted) setState(() => _buys = list);
  }

  void _edit() => setState(() {
        f = {
          'name': str(item['name']),
          'group': _groupOf(item),
          'qty': item['qty'] == null ? '' : bnDigits(plain(item['qty'])),
          'unit': str(item['unit']),
          'budget': truthy(item['budget']) ? bnDigits(plain(item['budget'])) : '',
          'note': str(item['note']),
        };
        _editing = true;
      });

  Future<bool> _run(Future<void> Function() fn, [String? ok]) async {
    setState(() => _busy = true);
    try {
      await fn();
      if (ok != null) notifySuccess(ok);
      await widget.scope.reload();
      return true;
    } catch (e) {
      notifyError(e);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    Object n(String k) => str(f[k]).trim().isEmpty ? '' : numOf(f[k]);
    if (await _run(() => FundApi.editItem(widget.scope.id, _id, {...f, 'qty': n('qty'), 'budget': n('budget')}), 'সংরক্ষিত') && mounted) setState(() => _editing = false);
  }

  Future<void> _remove() async {
    final pays = numOf(item['payments']);
    final text = pays > 0 ? 'এই খাতে ${bn(pays)}টি খরচ লেখা আছে; খরচগুলো হিসাবে থাকবে। “মুছে ফেলা” তালিকা থেকে ফিরিয়ে আনা যাবে।' : 'ভুল করে যোগ হলে সরান। ইতিহাসে লেখা থাকবে।';
    if (!await confirmAction(title: '“${item['name']}” ফর্দ থেকে সরাবেন?', text: text, confirmText: 'সরান')) return;
    if (await _run(() => FundApi.removeItem(widget.scope.id, _id), 'সরানো হয়েছে')) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _bought(item), pays = numOf(item['payments']);
    return Sheet(
      onClose: widget.onClose,
      title: _editing ? 'সম্পাদনা' : _groupOf(item),
      footer: !widget.canWrite
          ? null
          : _editing
              ? hs([Btn.soft('বাতিল', onTap: () => setState(() => _editing = false)), ex(Btn(_busy ? 'সংরক্ষণ…' : 'সংরক্ষণ', full: true, onTap: _busy ? null : _save))], gap: 8)
              : grid([
                  Btn.soft(
                    pays > 0 || !truthy(item['done']) ? '✓ কেনা হয়েছে' : 'কেনা হয়নি',
                    c: done ? null : tone('emerald', 700, 300),
                    p: pd(16, 12),
                    onTap: _busy || pays > 0 ? null : () => _run(() => FundApi.editItem(widget.scope.id, _id, {'done': !truthy(item['done'])})),
                  ),
                  Btn('৳ খরচ লিখুন', p: pd(24, 12), onTap: () => widget.onSpend(item)),
                ]),
      child: _editing ? _form() : _view(done),
    );
  }

  Widget _form() {
    Widget text(String k, String label, {String? hint, bool number = false, int lines = 1}) =>
        field(label, Input(value: str(f[k]), hint: hint, number: number, allow: number ? moneyChars : null, lines: lines, onChanged: (v) => setState(() => f[k] = v)));
    // সুপার অ্যাডমিন খরচ লেখা থাকলেও মুছতে পারেন (লেনদেনগুলো থেকে যায়)
    final canRemove = truthy(widget.scope.me['admin']) || (widget.canWrite && _buys != null && !_buys!.any((b) => b['status'] != 'rejected') && !truthy(item['payments']));
    return vs([
      text('name', 'নাম'),
      field('দল', Combo(value: str(f['group']), hint: 'দল', options: opts(widget.groups), onChange: (v, _) => setState(() => f['group'] = v))),
      hs([
        ex(text('qty', 'কতটা লাগবে', hint: 'যেমন: ৫', number: true)),
        ex(field('একক', Combo(value: str(f['unit']), hint: 'কেজি', options: opts(unitOptions), onChange: (v, _) => setState(() => f['unit'] = v)))),
      ], gap: 8),
      text('budget', 'বাজেট (আনুমানিক মোট টাকা)', hint: 'ঐচ্ছিক', number: true),
      text('note', 'নোট', hint: 'যেমন: কোন দোকান থেকে', lines: 2),
      if (canRemove) Padding(padding: po(t: 8), child: Align(alignment: Alignment.centerLeft, child: Tap(onTap: _busy ? null : _remove, child: T('ফর্দ থেকে সরান', s: 14, w: 600, c: tw('rose', 600))))),
    ], gap: 12);
  }

  Widget _stat(String label, String value, {Color? c, bool dim = false}) => box(
        vs([T(label, s: 12, c: C.muted), gapH(2), T(value, s: dim ? 14 : 18, w: dim ? 500 : 700, c: dim ? C.muted : c)]),
        bg: C.lineA(.35),
        r: 12,
        p: pd(14, 12),
      );

  Widget _view(bool done) {
    final budget = numOf(item['budget']), spent = numOf(item['spent']), left_ = numOf(item['left']);
    final over = truthy(item['over']);
    final lump = item['unit'] == lumpUnit;
    final buys = _buys;
    final who = <String, int>{};
    for (final b in buys ?? const <J>[]) {
      if (b['status'] == 'rejected' || b['kind'] == 'return') continue;
      final k = [b['holder'], b['via'], b['party'], '—'].firstWhere(truthy).toString();
      who[k] = (who[k] ?? 0) + 1;
    }
    Widget third(String value, String label, Color bg, [Color? c]) =>
        box(vs([T(value.isEmpty ? '—' : value, s: 14, w: 700, c: c, align: TextAlign.center), T(label, s: 12, c: c, align: TextAlign.center)]), bg: bg, r: 12, p: pa(8));
    final net = boughtText(item['bought']);
    return vs([
      hs([
        Padding(
          padding: po(t: 4),
          child: box(done ? const Center(child: Ic('check', size: 15, c: Colors.white, stroke: 2.6)) : null, w: 32, h: 32, r: 99, bg: done ? tw('emerald', 500) : null, bd: done ? null : C.line, bw: 2),
        ),
        ex(vs([
          T(str(item['name']), s: 20, lh: 27.5, w: 700),
          T(
            lump ? (done ? 'টাকা দেওয়া হয়েছে' : 'চুক্তির কাজ · শুধু টাকায়') : '${done ? 'কেনা হয়েছে' : 'এখনো কেনা হয়নি'}${item['qty'] != null ? ' · লাগবে ${bn(item['qty'])} ${str(item['unit'])}' : ''}',
            s: 14,
            c: C.muted,
          ),
        ])),
        if (widget.canWrite) Btn.soft('সম্পাদনা', icon: 'edit', iconSize: 14, r: 8, p: pd(12, 6), onTap: _edit),
      ], gap: 12, x: top),
      gapH(16),
      grid([
        _stat('খরচ হয়েছে', taka(spent), c: over ? tw('rose', 600) : null),
        _stat('বাজেট', budget > 0 ? taka(budget) : 'দেওয়া হয়নি', dim: budget <= 0),
      ]),
      if (budget > 0) ...[
        gapH(12),
        Bar(spent, budget, over: over),
        gapH(4),
        T(over ? 'বাজেটের চেয়ে ${taka(-left_)} বেশি' : 'বাজেটের ${taka(left_)} বাকি', s: 12, c: over ? tw('rose', 600) : C.muted),
      ],
      if (truthy(item['note'])) Padding(padding: po(t: 12), child: box(T(str(item['note']), s: 14), bg: C.lineA(.35), r: 12, p: pa(12))),
      gapH(20),
      TR([sp('কেনাকাটা'), if (net.isNotEmpty) sp(' · হাতে আছে $net', w: 400, c: C.muted)], s: 14, w: 700),
      gapH(8),
      if (numOf(item['payments']) > 0 || numOf(item['returns']) > 0)
        Padding(
          padding: po(b: 12),
          child: grid([
            third(boughtText(item['boughtGross']), 'মোট কেনা · ${bn(item['payments'])} বারে', C.lineA(.35)),
            third(boughtText(item['returned']), 'ফেরত · ${bn(item['returns'])} বার${truthy(item['returnedTk']) ? ' · ${taka(item['returnedTk'])}' : ''}', tint('cyan'), tone('cyan', 900, 200)),
            third(net, 'নিট', tint('emerald'), tone('emerald', 900, 200)),
          ], cols: 3),
        ),
      if (who.isNotEmpty) Padding(padding: po(b: 8), child: T('কে কিনেছেন: ${who.entries.map((e) => '${e.key} (${bn(e.value)} বার)').join(', ')}', s: 12, c: C.muted)),
      if (buys == null)
        T('আনা হচ্ছে…', s: 14, c: C.muted)
      else if (buys.isEmpty)
        Dashed(r: 12, p: pd(16, 20), child: T('এখনো কোনো খরচ লেখা হয়নি।${widget.canWrite ? '\nকিনলে নিচের “খরচ লিখুন” চাপুন।' : ''}', s: 14, c: C.muted, align: TextAlign.center))
      else
        box(divided([for (final b in buys) _buy(b)]), bd: C.line, r: 12),
      gapH(16),
      Btn.soft('এটি নিয়ে প্রশ্ন করুন', icon: 'chat', iconSize: 16, full: true, onTap: () {
        widget.onClose();
        widget.scope.ask(aboutItem(item));
      }),
      if (item['history'] is List && (item['history'] as List).isNotEmpty) ...[
        gapH(20),
        Tap(onTap: () => setState(() => _history = !_history), child: T('পরিবর্তনের ইতিহাস ${_history ? '⌄' : '›'}', s: 14, w: 600, c: C.muted)),
        if (_history) Padding(padding: po(t: 12), child: History(item['history'])),
      ],
    ]);
  }

  Widget _buy(J b) {
    final back = b['kind'] == 'return', off = b['status'] == 'rejected';
    final qty = qtyText(b['qtyNum'], b['qtyUnit']);
    final sub = joinParts([qty.isNotEmpty ? qty : b['qty'], truthy(b['holder']) ? b['holder'] : b['party']]);
    final deco = off ? TextDecoration.lineThrough : null;
    return Opacity(
      opacity: off ? .5 : 1,
      child: Padding(
        padding: pd(14, 10),
        child: hs([
          ex(vs([
            wr([
              if (back) badge('ফেরত', bg: tint('cyan', 100, .15), c: tone('cyan', 800, 200), r: 4, p: pd(6), w: 400),
              T(dateBn(b['date'], Df.dML), s: 14, w: 500, deco: deco),
              if (b['status'] == 'pending') badge('অনুমোদনের অপেক্ষায়', bg: tint('amber', 100, .15), c: tone('amber', 700, 300), r: 4, p: pd(6), w: 400),
            ], gap: 6),
            T(sub.isEmpty ? '—' : sub, s: 12, c: C.muted, max: 1, deco: deco),
          ])),
          T('${back ? '+' : ''}${taka(b['amount'])}', s: 14, w: 700, c: back ? tone('cyan', 700, 300) : null, deco: deco),
        ], gap: 12),
      ),
    );
  }
}

class _RenameGroup extends StatefulWidget {
  const _RenameGroup({required this.scope, required this.from, required this.groups, required this.onClose});

  final FundScope scope;
  final String from;
  final Set<String> groups;
  final VoidCallback onClose;

  @override
  State<_RenameGroup> createState() => _RenameGroupState();
}

class _RenameGroupState extends State<_RenameGroup> {
  late String _to = widget.from;
  bool _busy = false;

  bool get _clash => !_same(_to, widget.from) && widget.groups.any((g) => _same(g, _to));

  Future<void> _save() async {
    final to = _to.trim(), clash = _clash;
    if (to.isEmpty || _same(to, widget.from)) return widget.onClose();
    setState(() => _busy = true);
    try {
      await FundApi.renameGroup(widget.scope.id, widget.from, to);
      notifySuccess(clash ? '“$to” দলের সাথে মিলিয়ে দেওয়া হলো' : 'দলের নাম বদলানো হয়েছে');
      widget.scope.reload();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Sheet(
        onClose: widget.onClose,
        title: 'দলের নাম',
        footer: Btn(_busy ? 'সংরক্ষণ…' : 'সংরক্ষণ', busy: _busy, full: true, onTap: _save),
        child: vs([
          Input(value: _to, autofocus: true, onChanged: (v) => setState(() => _to = v), onSubmit: (_) => _save()),
          if (_clash) T('“${_to.trim()}” দল আগে থেকেই আছে; সংরক্ষণ করলে দুটো দল এক হয়ে যাবে।', s: 14, c: tone('amber', 700, 300)),
        ], gap: 8),
      );
}
