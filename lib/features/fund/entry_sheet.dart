import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

const _party = {
  'income': 'কার কাছ থেকে',
  'expense': 'কাকে / কোন দোকানে দেওয়া হলো',
  'advance': 'কাকে অগ্রিম দেওয়া হলো',
  'refund': 'কে ফেরত দিলেন',
  'out': 'কোথায় পাঠানো হলো',
  'credit': 'কোন দোকান থেকে বাকিতে আনা হলো',
  'settle': 'কোন দোকানের বাকি শোধ হলো',
  'return': 'কোন দোকানে ফেরত দেওয়া হলো',
};

/// আয়ের উৎস অনুযায়ী "কে দিলেন" ঘরের নাম ও উদাহরণ
const _giver = {
  'chada': ('কার চাঁদা', 'যেমন: সুমন দাস'),
  'guest': ('অনুদানদাতার নাম', 'যেমন: রতন সাহা (ঢাকা)'),
  'pronami': ('কে প্রণামী দিলেন', 'নাম, না জানলে ফাঁকা রাখুন'),
  'sponsor': ('স্পন্সরের নাম', 'প্রতিষ্ঠান বা ব্যক্তি, যেমন: মা টেলিকম'),
  'transfer': ('কোন তহবিল থেকে', 'যেমন: ক্লাবের সাধারণ তহবিল'),
  'other': ('কার কাছ থেকে', 'নাম (ঐচ্ছিক)'),
};

/// গ্রামবাসীর চাঁদা ও প্রণামী একই জিনিস: নতুন লেখায় একটিই বাছাই, নাম আসে প্রণামীর তালিকা থেকে।
/// আগে আলাদা করে লেখা "প্রণামী" এন্ট্রি যেমন ছিল তেমনই থাকে।
final _newSources = {...fundSources, 'chada': 'গ্রামবাসীর চাঁদা ও প্রণামী'}..remove('pronami');
const _listed = {'chada', 'pronami'};
const _giverRequired = {'guest', 'sponsor', 'transfer'};
const _holder = {
  'income': 'টাকা কার হাতে জমা হলো',
  'refund': 'ফেরতের টাকা কার হাতে এলো',
  'return': 'ফেরতের টাকা কার হাতে এলো',
  'expense': 'কার হাতের টাকা থেকে খরচ',
  'advance': 'কার হাত থেকে অগ্রিম দেওয়া হলো',
  'out': 'কার হাত থেকে পাঠানো হলো',
  'handover': 'কার কাছ থেকে',
  'credit': 'দায়িত্বে কে (কার নামে বাকি)',
  'settle': 'কার হাতের টাকা থেকে শোধ',
};

/// আয় / ব্যয় / অগ্রিম / ফেরত লেখার ফর্ম (নতুন বা বদল)।
class EntrySheet extends StatefulWidget {
  const EntrySheet({super.key, required this.scope, required this.onClose, required this.onSaved, this.entry, this.preset});

  final FundScope scope;
  final VoidCallback onClose, onSaved;
  final J? entry, preset;

  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  late final J f;
  bool _busy = false;
  String _newGroup = '';

  /// তালিকায় নেই এমন নতুন নামের ধার্য, আর যোগ হওয়ার পর তার (নাম, id): জমা আটকে গেলে আবার চাপলে নামটি দুবার যোগ হয় না
  String _newFixed = '', _newOk = '';
  (String, String)? _made;

  J get _data => widget.scope.data;
  bool get _manager => widget.scope.manager;
  bool get _member => widget.scope.member;
  J? get _entry => widget.entry;

  @override
  void initState() {
    super.initState();
    Catalog.instance
      ..addListener(_redraw)
      ..ensure();
    f = {
      'kind': 'expense', 'amount': '', 'date': todayIso(), 'party': '', 'note': '', 'method': 'cash', 'source': 'chada', 'sourceLabel': '', //
      'itemId': '', 'category': '', 'pledgeId': '', 'advanceId': '', 'qty': '', 'qtyNum': '', 'qtyUnit': 'কেজি', 'holder': '', 'toHolder': '', 'via': '', 'receipt': '',
    };
    final e = _entry;
    if (e != null) {
      f
        ..addAll(e)
        ..addAll({
          'amount': plain(e['amount']),
          for (final k in ['itemId', 'pledgeId', 'advanceId', 'party', 'note', 'sourceLabel', 'category', 'holder', 'toHolder', 'via']) k: str(e[k]),
          'source': truthy(e['source']) ? e['source'] : 'other',
          'qtyNum': truthy(e['qtyNum']) ? plain(e['qtyNum']) : '',
          'qtyUnit': truthy(e['qtyUnit']) ? e['qtyUnit'] : 'কেজি',
        });
    } else {
      final p = widget.preset ?? const {};
      f['holder'] = widget.scope.myName;
      final it = truthy(p['itemId']) ? _items.where((i) => idOf(i) == str(p['itemId'])).firstOrNull : null;
      if (truthy(it?['unit'])) f['qtyUnit'] = it!['unit'];
      f.addAll(p);
    }
  }

  @override
  void dispose() {
    Catalog.instance.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  void _set(J patch) => setState(() => f.addAll(patch));
  String _s(String k) => str(f[k]);

  List<J> get _items => maps(_data['items']);
  List<J> get _shops => maps(_data['shops']);

  /// টিম, কমিটি ও আগে যাঁদের হাতে টাকা ছিল, সবার নাম
  List<Opt> get _people {
    final ev = widget.scope.event;
    return opts({
      for (final k in ['managers', 'assistants', 'committee'])
        for (final p in maps(ev[k])) str(p['name']),
      for (final h in maps(_data['holders'])) str(h['name']),
    }.where((n) => n.isNotEmpty && n != nobody));
  }

  /// লেখাটি কার হাতে কত বাড়ায় বা কমায়
  static List<(String, double)> _effect(J e) {
    final a = numOf(e['amount']);
    final holder = str(e['holder']), adv = truthy(e['advanceId']);
    if (a == 0 || (truthy(e['status']) && e['status'] != 'approved')) return [];
    return switch (e['kind']) {
      'handover' => [(holder, -a), (str(e['toHolder']), a)],
      'income' || 'refund' => [(holder, a)],
      'return' => adv ? [] : [(holder, a)],
      'credit' => [],
      'expense' when adv => [],
      _ => [(holder, -a)],
    };
  }

  Widget _handPreview() {
    String name(String n) => n.trim().isEmpty ? nobody : n.trim();
    final me = str(truthy(_entry?['holder']) ? _entry!['holder'] : widget.scope.myName);
    final rows = _effect({...f, 'status': 'approved', if (!_manager) 'holder': me}).where((r) => r.$1.trim().isNotEmpty).toList();
    if (rows.isEmpty || numOf(f['amount']) <= 0) return const SizedBox.shrink();
    final kind = f['kind'];
    final word = kind == 'income' || kind == 'refund' ? 'জমার' : kind == 'handover' ? 'দেওয়ার' : 'খরচের';
    return box(
      vs([
        for (final (h, d) in rows)
          () {
            final balance = numOf(maps(_data['holders']).where((x) => x['name'] == name(h)).firstOrNull?['balance']);
            final old = _entry == null ? 0.0 : _effect(_entry!).where((r) => name(r.$1) == name(h)).fold<double>(0, (t, r) => t + r.$2);
            final before = balance - old, after = before + d;
            return vs([
              TR([
                sp('${name(h)}-এর হাতে আছে ', c: C.muted),
                b(signedTaka(before)),
                sp(' → ${d > 0 && kind == 'handover' ? 'পাওয়ার' : word} পর ', c: C.muted),
                b(signedTaka(after), c: after < 0 ? tw('rose', 600) : d > 0 ? tone('emerald') : null),
              ], s: 12),
              if (after < 0) T('হাতে এত টাকা নেই: বাকিটা নিজের পকেট থেকে, পরে তহবিল থেকে ফেরত পাবেন।', s: 12, c: tw('rose', 600)),
            ]);
          }(),
      ], gap: 4),
      mg: po(t: 8),
      bg: C.lineA(.3),
      r: 8,
      p: pd(12, 8),
    );
  }

  J? get _shop => _shops.where((x) => str(x['name']).trim().toLowerCase() == _s('party').replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase()).firstOrNull;
  double get _shopDue {
    final shop = _shop;
    if (shop == null) return 0;
    final e = _entry;
    final own = e != null && e['kind'] == 'settle' && e['status'] != 'rejected' && e['party'] == shop['name'];
    return numOf(shop['due']) + (own ? numOf(e['amount']) : 0);
  }

  J? get _item => _items.where((i) => idOf(i) == _s('itemId') && _s('itemId').isNotEmpty).firstOrNull;
  List<J> get _pledges => maps(_data['pledges']);
  J? get _pledge => _pledges.where((p) => idOf(p) == _s('pledgeId')).firstOrNull;
  J get _campaign => mapOf(widget.scope.event['campaign']);

  /// নতুন চাঁদা/প্রণামী: নাম প্রণামীর তালিকা থেকে (তালিকা যুক্ত না থাকলে তহবিলের নিজের ধার্য তালিকা থেকে)
  bool get _fromList => _entry == null && f['kind'] == 'income' && f['source'] == 'chada';
  bool get _listClosed => _fromList && _campaign['status'] == 'closed';
  bool get _noList => _fromList && _campaign.isEmpty && _pledges.isEmpty;
  bool get _toPronami => _fromList && _campaign.isNotEmpty && (_pledge == null || truthy(_pledge!['linked']));
  List<J> get _advances => [for (final a in maps(_data['advances'])) if (numOf(a['left']) > 0 || idOf(a) == _s('advanceId')) a];

  List<Opt> get _itemOptions {
    final have = {for (final i in _items) str(i['name']).trim().toLowerCase()};
    final seen = <String>{};
    return [
      for (final i in _items)
        Opt(
          str(i['name']),
          value: idOf(i),
          hint: truthy(i['budget']) ? '${taka(i['spent'])} / ${taka(i['budget'])}' : truthy(i['spent']) ? taka(i['spent']) : '',
          group: 'ফর্দ · ${truthy(i['group']) ? i['group'] : 'সাধারণ'}',
        ),
      if (_member)
        for (final c in Catalog.instance.items)
          if (!have.contains(str(c['name']).trim().toLowerCase()) && seen.add(str(c['name'])))
            Opt(str(c['name']), value: 'tpl:${c['_id'] ?? c['name']}', hint: truthy(c['price']) ? 'আনুমানিক ${taka(c['price'])}' : '', group: 'তৈরি ফর্দ · ${c['group']}', data: c),
    ];
  }

  Future<void> _pickItem(String text, Opt? o) async {
    final unitFree = _s('qtyNum').isEmpty;
    if (o != null && o.data == null) {
      final it = _items.where((i) => idOf(i) == o.value).firstOrNull;
      return _set({'itemId': o.value, 'category': o.label, if (truthy(it?['unit']) && unitFree) 'qtyUnit': it!['unit']});
    }
    _set({'itemId': '', 'category': text});
    // তৈরি ফর্দের খাত: টিম বাছলে খাতটি ফর্দেও যোগ হয়ে যায়
    final c = o?.data;
    if (c is! J || !_member) return;
    try {
      final made = (await FundApi.addItems(widget.scope.id, [
        {'name': o!.label, 'group': c['group'], 'unit': c['unit'] ?? '', if (c['_id'] != null) 'catalogId': c['_id']},
      ], {'saveToCatalog': false}))
          .firstOrNull;
      widget.scope.reload();
      if (!mounted) return;
      _set({'itemId': str(made?['_id']), 'category': o.label, if (truthy(made?['unit']) && unitFree) 'qtyUnit': made!['unit']});
    } catch (e) {
      notifyError(e);
    }
  }

  String get _warn {
    final amount = numOf(f['amount']), kind = f['kind'], shop = _shop, item = _item, pledge = _pledge;
    if (kind == 'settle' && shop != null && amount > _shopDue) return '“${shop['name']}” দোকানে বাকি ${taka(_shopDue)}; এর বেশি শোধ লেখা যাবে না।';
    if ((kind == 'expense' || kind == 'credit') && item != null && numOf(item['budget']) > 0) {
      final own = _entry?['status'] == 'approved' && str(_entry!['itemId']) == _s('itemId') ? numOf(_entry!['amount']) : 0;
      if (numOf(item['spent']) + amount - own > numOf(item['budget'])) {
        return 'এই খরচে "${item['name']}" খাত বাজেট ${taka(item['budget'])} ছাড়িয়ে যাবে। সমস্যা নেই, লেখা যাবে; ম্যানেজার দেখে অনুমোদন দেবেন।';
      }
    }
    if (kind == 'income' && pledge != null && _entry == null && amount > numOf(pledge['due'])) {
      return numOf(pledge['due']) == 0 ? 'এই নামের ধার্য চাঁদা আগেই পুরো জমা হয়েছে; এটি বাড়তি জমা হিসেবে যোগ হবে।' : 'বাকি ${taka(pledge['due'])}, এর বেশি দিলে বাড়তিটুকুও জমা হবে।';
    }
    if (kind == 'expense' && _s('advanceId').isNotEmpty) {
      final a = _advances.where((x) => idOf(x) == _s('advanceId')).firstOrNull;
      if (a != null && amount > numOf(a['left'])) return 'অগ্রিমে বাকি ${taka(a['left'])}; বেশিটুকু ${a['party']} নিজে থেকে দিয়েছেন ধরা হবে, পরে তাঁকে তহবিল থেকে দিতে হবে।';
    }
    return '';
  }

  Future<void> _save() async {
    final amount = numOf(f['amount']), kind = _s('kind'), source = _s('source');
    final party = _s('party').trim(), category = _s('category').trim();
    final error = switch (kind) {
      _ when amount <= 0 => 'টাকার পরিমাণ লিখুন',
      'income' when _listClosed => 'প্রণামীর তালিকা বন্ধ; এখন আর জমা লেখা যাবে না',
      'income' when _noList => 'আগে প্রণামীর তালিকা খুলুন',
      'income' when _fromList && party.isEmpty => 'প্রণামীর তালিকা থেকে নাম বাছুন',
      // আধা লেখা নাম যেন ভুল করে নতুন নাম হয়ে তালিকায় না ঢোকে: নতুন নামে আলাদা করে টিক লাগে
      'income' when _fromList && _s('pledgeId').isEmpty && _newOk != party => '“$party” তালিকায় নেই। তালিকা থেকে নাম বাছুন, অথবা নতুন নাম হলে টিক দিন',
      'income' when _giverRequired.contains(source) && party.isEmpty => '${_giver[source]!.$1} লিখুন',
      'advance' || 'out' when party.isEmpty => '${_party[kind]} — লিখুন',
      'refund' when _s('advanceId').isEmpty => 'কোন অগ্রিমের টাকা ফেরত এলো, বাছুন',
      'handover' when _s('holder').trim().isEmpty || _s('toHolder').trim().isEmpty => 'কার কাছ থেকে কার কাছে টাকা গেল, দুটো নামই লিখুন',
      'credit' when party.isEmpty => 'দোকানের নাম লিখুন',
      'settle' when party.isEmpty => 'কোন দোকানের বাকি শোধ, বাছুন',
      'settle' when _shop != null && amount > _shopDue => '“${_shop!['name']}” দোকানে বাকি ${taka(_shopDue)}; এর বেশি শোধ লেখা যায় না',
      _ => '',
    };
    if (error.isNotEmpty) return notifyError(error);
    final qty = const {'expense', 'credit', 'return'}.contains(kind) && _s('qtyNum').isNotEmpty;
    final body = <String, dynamic>{
      ...f,
      'amount': amount,
      'qtyNum': qty ? numOf(f['qtyNum']) : '',
      'qtyUnit': qty ? f['qtyUnit'] : '',
      if (kind != 'credit') 'via': '',
      if (kind != 'handover') 'toHolder': '',
      if (kind == 'income' && source != 'chada') 'pledgeId': '',
      if (!const {'expense', 'advance', 'credit', 'return'}.contains(kind)) ...{'itemId': '', 'category': ''},
      if (!const {'expense', 'refund', 'return'}.contains(kind)) 'advanceId': '',
    }..removeWhere((k, _) => const {'history', 'createdBy', 'approvedBy', '_id', 'eventId'}.contains(k));
    if (kind != 'income') {
      body
        ..remove('source')
        ..addAll({'pledgeId': '', 'sourceLabel': ''});
    }
    setState(() => _busy = true);
    try {
      // ফর্দে নেই এমন নতুন খাত: বাছাই করা দলে ফর্দেও যোগ হয়
      if (_entry == null && _isNewItem && !_items.any((i) => str(i['name']).trim().toLowerCase() == category.toLowerCase())) {
        final made = await FundApi.addItems(widget.scope.id, [
          {'name': category, 'group': _newGroup.trim().isEmpty ? 'সাধারণ' : _newGroup.trim(), 'unit': qty ? f['qtyUnit'] : ''},
        ]);
        if (made.isNotEmpty) body['itemId'] = idOf(made.first);
      }
      // চাঁদা ও প্রণামী: তালিকায় না থাকলে নামটি আগে তালিকায় যোগ হয়, তারপর সেই নামেই জমা
      final pronami = _toPronami;
      if (_fromList && _s('pledgeId').isEmpty) {
        if (_made?.$1 != party) {
          final made = (await FundApi.addPledges(widget.scope.id, [
            {'name': party, 'amount': numOf(_newFixed)},
          ]))
              .firstOrNull;
          if (made == null) {
            widget.scope.reload();
            throw '“$party” তালিকায় আগে থেকেই আছে; তালিকা থেকে নামটি বাছুন';
          }
          _made = (party, idOf(made));
        }
        body['pledgeId'] = _made!.$2;
      }
      if (pronami) {
        await FundApi.payPledge(widget.scope.id, str(body['pledgeId']), {'amount': amount, 'note': f['note'], 'date': f['date'], 'method': f['method'], if (_manager) 'holder': f['holder']});
      } else {
        _entry == null ? await FundApi.addEntry(widget.scope.id, body) : await FundApi.editEntry(widget.scope.id, idOf(_entry!), body);
      }
      notifySuccess(pronami ? 'প্রণামীর তালিকা ও তহবিলে জমা হয়েছে' : _manager ? 'হিসাবে যোগ হয়েছে' : 'জমা হয়েছে · ম্যানেজারের অনুমোদনের অপেক্ষায়');
      widget.onSaved();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _isNewItem => _member && const {'expense', 'credit', 'return'}.contains(f['kind']) && _s('itemId').isEmpty && _s('category').trim().isNotEmpty;

  Widget _gap(Widget child, [double t = 16]) => Padding(padding: po(t: t), child: child);
  Widget _link(String text, VoidCallback run) => Align(alignment: Alignment.centerLeft, child: Tap(onTap: run, child: Padding(padding: pd(0, 4), child: T(text, s: 12, c: C.muted, deco: TextDecoration.underline))));

  @override
  Widget build(BuildContext context) {
    final kind = _s('kind'), k = kinds[kind] ?? kinds['expense']!;
    final amount = numOf(f['amount']);
    return Sheet(
      onClose: widget.onClose,
      title: _entry != null ? 'এন্ট্রি বদলান' : 'নতুন লেনদেন',
      footer: hs([
        ex(T(_toPronami ? 'প্রণামীর তালিকা ও তহবিল, দুই জায়গাতেই একসাথে জমা হবে' : _manager ? 'আপনি ম্যানেজার: সরাসরি হিসাবে যোগ হবে' : 'ম্যানেজার অনুমোদন দিলে হিসাবে যোগ হবে', s: 12, lh: 16.5, c: C.muted)),
        Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : _entry != null ? 'বদল সংরক্ষণ' : 'সংরক্ষণ', onTap: _save, busy: _busy, r: 8),
      ], gap: 12),
      child: vs([
        box(
          grid([
            for (final e in kinds.entries)
              Tap(
                onTap: () => _set({'kind': e.key}),
                child: box(
                  vs([
                    Ic(e.value.icon, size: 17, c: e.key == kind ? e.value.tone : C.muted),
                    T(e.value.label, s: 11, lh: 13.75, w: 600, c: e.key == kind ? e.value.tone : C.muted, align: TextAlign.center),
                  ], gap: 2, x: CrossAxisAlignment.center),
                  bg: e.key == kind ? C.surface : null,
                  r: 12,
                  p: pd(2, 8),
                ),
              ),
          ], cols: 4, gap: 4),
          bg: C.lineA(.5),
          r: 8,
          p: pa(6),
        ),
        _gap(field(
          'টাকার পরিমাণ',
          _AmountBox(
            kind: k,
            autofocus: _entry == null,
            value: _s('amount'),
            onChanged: (v) => _set({'amount': v}),
          ),
          hint: amount > 0 ? '${bn(amount)} টাকা' : null,
        )),
        if (kind == 'income') _income(),
        if (kind == 'credit')
          _gap(note('দোকান থেকে টাকা না দিয়ে জিনিস আনলে এটি লিখুন। খরচ হিসেবে ধরা হবে, কিন্তু কারো হাত থেকে এখন টাকা কমবে না; দোকানের বাকিতে যোগ হবে। পরে টাকা দিলে “দোকানের বাকি শোধ” লিখুন।', bg: tint('orange'), c: dl(tw('orange', 900), tw('orange', 200))), 12),
        if (kind == 'settle')
          _gap(field(
            'কোন দোকানের বাকি শোধ',
            Combo(
              value: _s('party'),
              free: false,
              hint: 'দোকান বাছুন',
              empty: 'কোনো দোকানে বাকি নেই',
              options: [for (final x in _shops) if (numOf(x['due']) > 0 || x['name'] == _entry?['party']) Opt(str(x['name']), hint: 'বাকি ${taka(x['due'])}')],
              onChange: (_, o) => _set({'party': o?.value ?? ''}),
            ),
            hint: _shop == null ? null : 'এই দোকানে বাকি ${taka(_shopDue)} · মোট বাকিতে আনা ${taka(_shop!['credit'])}',
          )),
        if (kind == 'return')
          _gap(note('বেশি কেনা জিনিস দোকানে ফেরত দিয়ে টাকা ফেরত পেলে এটি লিখুন। খাত, কতটা ফেরত দিলেন ও কত টাকা পেলেন লিখুন; খরচ ও কেনা পরিমাণ থেকে বাদ যাবে, টাকা যিনি পেলেন তাঁর হাতে যোগ হবে।', bg: tint('cyan'), c: dl(tw('cyan', 900), tw('cyan', 200))), 12),
        if (const {'expense', 'advance', 'credit', 'return'}.contains(kind)) _itemField(kind),
        if (kind == 'refund' || (kind == 'expense' && _advances.isNotEmpty)) _advanceField(kind),
        _gap(field(_holder[kind] ?? '', _manager ? _peopleBox('holder', 'নাম খুঁজুন বা লিখুন') : _ownHand())),
        if (kind == 'handover') ...[
          _gap(field('কার হাতে দেওয়া হলো', _peopleBox('toHolder', 'নাম')), 12),
          _gap(T('হস্তান্তরে তহবিলের মোট টাকা বদলায় না, শুধু টাকা এক জনের হাত থেকে আরেক জনের হাতে যায়।', s: 12, c: C.muted), 8),
        ],
        _handPreview(),
        if (kind == 'credit') ...[
          _gap(field(
            _party['credit']!,
            Combo(
              value: _s('party'),
              live: true,
              onChange: (v, _) => _set({'party': v}),
              options: [for (final x in _shops) Opt(str(x['name']), hint: truthy(x['due']) ? 'বাকি ${taka(x['due'])}' : 'বাকি নেই')],
              hint: 'দোকানের নাম, যেমন: মা স্টোর',
            ),
          )),
          _gap(field('কার মাধ্যমে আনা হলো', _peopleBox('via', 'যিনি দোকান থেকে জিনিস আনলেন'), opt: '(ঐচ্ছিক)', hint: 'নিজে না গিয়ে অন্য কাউকে দিয়ে আনালে তাঁর নাম লিখুন।')),
        ],
        if (const {'expense', 'advance', 'out', 'return'}.contains(kind)) _gap(field(_party[kind]!, Input(value: _s('party'), onChanged: (v) => _set({'party': v}), hint: 'নাম'))),
        if (_warn.isNotEmpty) _gap(note(_warn, bg: tint('amber'), c: dl(tw('amber', 900), tw('amber', 200)), r: 12), 12),
        _gap(hs([
          ex(field('তারিখ', DateInput(value: _s('date'), max: todayIso(), onChanged: (v) => _set({'date': v})))),
          ex(const {'expense', 'credit', 'return'}.contains(kind) && _item?['unit'] != lumpUnit
              ? field(
                  kind == 'return' ? 'কতটুকু ফেরত' : 'কতটুকু কেনা (ঐচ্ছিক)',
                  hs([
                    ex(Input(value: _s('qtyNum'), number: true, allow: qtyChars, hint: '১.৫', p: pd(12, 12), onChanged: (v) => _set({'qtyNum': v}))),
                    SizedBox(width: 92, child: Combo(value: _s('qtyUnit'), p: pd(8, 12), onChange: (v, _) => _set({'qtyUnit': v}), options: opts(unitOptions), hint: 'একক')),
                  ], gap: 6),
                )
              : const SizedBox()),
        ], gap: 12, x: top)),
        _gap(field('মাধ্যম', Chips(value: _s('method'), onChange: (v) => _set({'method': v}), options: fundMethods))),
        _gap(field('নোট (ঐচ্ছিক)', Input(value: _s('note'), lines: 2, onChanged: (v) => _set({'note': v}), hint: 'বিস্তারিত, ভাউচার নম্বর ইত্যাদি'))),
      ]),
    );
  }

  Widget _peopleBox(String key, String hint) => Combo(value: _s(key), live: true, onChange: (v, _) => _set({key: v}), options: _people, hint: hint);

  Widget _ownHand() => box(
        hs([ex(T(str([_entry?['holder'], widget.scope.myName, 'আপনি'].firstWhere(truthy)), s: 16, max: 1)), T('নিজে থেকে', s: 12, c: C.muted)], gap: 8),
        bg: C.lineA(.35),
        bd: C.line,
        r: 12,
        p: pd(16, 12),
      );

  Widget _income() {
    final source = _s('source'), giver = _giver[source] ?? _giver['other']!;
    final e = _entry;
    return _gap(vs([
      const Lbl('আয়ের উৎস'),
      Chips(
        value: source,
        onChange: (v) => _set({'source': v}),
        // যুক্ত তালিকার তহবিলে অন্য আয়কে চাঁদায় বদলানো যায় না; পুরনো এন্ট্রির নিজের উৎস দেখা যায়
        options: e == null ? _newSources : {for (final s in fundSources.entries) if (_campaign.isEmpty || !_listed.contains(s.key) || _listed.contains(e['source'])) s.key: s.value},
      ),
      if (_fromList)
        _gap(_listClosed || _noList ? _listMissing() : _fromPronami(), 12)
      else ...[
        if (e != null && _listed.contains(source) && _campaign.isNotEmpty && _s('pledgeId').isEmpty)
          box(T('এটি প্রণামীর তালিকার বাইরে আগে লেখা আয়; তালিকার কারো জমায় ধরা নেই।', s: 13, lh: 21, c: C.muted), mg: po(t: 12), bd: C.line, r: 8, p: pd(12, 8)),
        _gap(field(giver.$1, Input(value: _s('party'), onChanged: (v) => _set({'party': v}), hint: giver.$2), opt: _giverRequired.contains(source) ? null : '(ঐচ্ছিক)'), 12),
      ],
      if (source != 'chada')
        _gap(field('বিস্তারিত (ঐচ্ছিক)', Combo(value: _s('sourceLabel'), live: true, onChange: (v, _) => _set({'sourceLabel': v}), options: opts(incomeHints), hint: 'যেমন: সরকারী অনুদান')), 12),
    ]));
  }

  Widget _listMissing() => box(
        vs([
          T(
            _listClosed
                ? '${_campaign['title']}-এর প্রণামীর তালিকা বন্ধ, তাই নতুন জমা লেখা যাবে না।'
                : 'এই তহবিলে এখনো প্রণামীর তালিকা খোলা হয়নি। কার কত ধার্য আর কত জমা মেলাতে ${_manager ? 'আগে তালিকা খুলুন।' : 'ম্যানেজারকে আগে তালিকা খুলতে বলুন।'}',
            s: 13,
            lh: 21,
            c: dl(tw('amber', 900), tw('amber', 200)),
          ),
          if (_noList && _manager)
            Btn('প্রণামীর তালিকা খুলতে যান', r: 8, onTap: () {
              widget.onClose();
              widget.scope.go('pledges');
            }),
        ], gap: 8),
        bg: tint('amber'),
        r: 8,
        p: pd(12, 10),
      );

  Widget _fromPronami() {
    final p = _pledge, name = _s('party').trim();
    final due = numOf(p?['due']);
    Widget cell(String label, String value, [Color? c]) => ex(vs([T(label, s: 11, c: C.muted), T(value, w: 700, c: c)], x: CrossAxisAlignment.center));
    return vs([
      const Lbl('কার চাঁদা বা প্রণামী'),
      Combo(
        value: _s('party'),
        hint: 'প্রণামীর তালিকা থেকে নাম খুঁজুন',
        max: 500,
        options: [
          for (final x in _pledges)
            Opt(
              str(x['name']),
              value: idOf(x),
              hint: numOf(x['due']) > 0 ? 'বাকি ${taka(x['due'])}' : numOf(x['amount']) > 0 ? 'পরিশোধিত' : 'ধার্য হয়নি',
              group: truthy(x['group']) ? str(x['group']) : null,
            ),
        ],
        onChange: (text, o) => _set({'pledgeId': o?.value ?? '', 'party': o?.label ?? text}),
      ),
      if (p != null)
        box(
          hs([
            cell('ধার্য', numOf(p['amount']) > 0 ? taka(p['amount']) : 'হয়নি'),
            cell('আগে জমা', taka(p['paid']), tone('emerald')),
            cell('বাকি', taka(due), due > 0 ? tw('rose', 600) : null),
          ]),
          mg: po(t: 8),
          bg: C.lineA(.25),
          r: 8,
          p: pd(0, 8),
        ),
      if (due > 0 && numOf(f['amount']) != due) _gap(Btn.soft('বাকি পুরোটা দিলেন: ${taka(due)}', r: 99, p: pd(12, 6), onTap: () => _set({'amount': plain(due)})), 8),
      if (p == null && name.isNotEmpty)
        Padding(
          padding: po(t: 8),
          child: Dashed(
            c: C.brandA(.5),
            p: pa(10),
            child: vs([
              T('“$name” তালিকায় নেই। উপরে চাপ দিয়ে তালিকা থেকে বাছুন, অথবা:', s: 13),
              Check(value: _newOk == name, label: 'নতুন নাম হিসেবে তালিকায় যোগ করুন', onChange: (v) => setState(() => _newOk = v ? name : '')),
              if (_newOk == name) Input(value: _newFixed, number: true, allow: moneyChars, hint: 'ধার্য কত (ঐচ্ছিক)', onChanged: (v) => setState(() => _newFixed = v)),
            ], gap: 6),
          ),
        ),
      const Hint('নাম ছাড়া থালা বা বাক্সের প্রণামী হলে উৎস “অন্যান্য” বাছুন।'),
    ]);
  }

  Widget _itemField(String kind) => _gap(vs([
        Lbl(kind == 'return' ? 'কোন জিনিস ফেরত দিলেন' : 'খাত'),
        Combo(value: str(_item?['name'] ?? f['category']), options: _itemOptions, hint: 'খাত খুঁজুন, যেমন: কাঁচা মরিচ', onChange: _pickItem),
        const Hint('ফর্দের খাত, তৈরি ফর্দ থেকে, অথবা নিজে নতুন নাম লিখুন।'),
        if (_entry == null && _isNewItem)
          Padding(
            padding: po(t: 8),
            child: Dashed(
              c: C.brandA(.5),
              p: pa(10),
              child: vs([
                T('“${_s('category').trim()}” ফর্দে নেই। সংরক্ষণ করলে ফর্দেও যোগ হবে, এই দলে:', s: 13),
                Combo(
                  value: _newGroup.isEmpty ? 'সাধারণ' : _newGroup,
                  onChange: (v, _) => setState(() => _newGroup = v.trim()),
                  options: opts({'সাধারণ', for (final i in _items) truthy(i['group']) ? str(i['group']) : 'সাধারণ', for (final c in Catalog.instance.items) str(c['group'])}.where((g) => g.isNotEmpty)),
                  hint: 'দল বাছুন বা নতুন নাম লিখুন',
                ),
              ], gap: 6),
            ),
          ),
      ]));

  Widget _advanceField(String kind) {
    final adv = _advances.where((a) => idOf(a) == _s('advanceId')).firstOrNull;
    return _gap(vs([
      Lbl(kind == 'refund' ? 'কোন অগ্রিমের ফেরত' : 'অগ্রিমের টাকা থেকে খরচ? (ঐচ্ছিক)'),
      Combo(
        value: adv == null ? '' : '${adv['party']} · ${taka(adv['amount'])}',
        free: false,
        hint: kind == 'refund' ? 'অগ্রিম বাছুন' : 'না, তহবিল থেকে সরাসরি',
        empty: 'খোলা কোনো অগ্রিম নেই',
        options: [for (final a in _advances) Opt('${a['party']} · ${taka(a['amount'])}', value: idOf(a), hint: 'হাতে ${taka(a['left'])}')],
        onChange: (_, o) => _set({'advanceId': o?.value ?? ''}),
      ),
      if (_s('advanceId').isNotEmpty && kind == 'expense') _link('অগ্রিম থেকে নয়', () => _set({'advanceId': ''})),
      if (kind == 'refund' && _advances.isEmpty) const Hint('খোলা কোনো অগ্রিম নেই।'),
    ]));
  }
}

class _AmountBox extends StatefulWidget {
  const _AmountBox({required this.kind, required this.value, required this.onChanged, required this.autofocus});

  final Kind kind;
  final String value;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<_AmountBox> createState() => _AmountBoxState();
}

class _AmountBoxState extends State<_AmountBox> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => box(
        Input(
          bare: true,
          focus: _focus,
          autofocus: widget.autofocus,
          number: true,
          allow: moneyChars,
          value: widget.value,
          onChanged: widget.onChanged,
          hint: '০',
          style: ts(30, w: 700),
          p: pd(8, 12),
          lead: T('${widget.kind.sign}৳', s: 24, w: 700, c: widget.kind.tone),
        ),
        bg: widget.kind.bg,
        bd: _focus.hasFocus ? C.brand : const Color(0x00000000),
        bw: 2,
        r: 8,
        p: pd(16),
      );
}
