import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';

/*
 * আয় ও ব্যয়ের তালিকা, নতুন আয়/ব্যয়, পূজার হিসাব।
 */

/// সার্ভারের মোট হিসাব: সব পাতা মিলিয়ে
class FinSum {
  FinSum(this.total, this.type, this.cat);

  factory FinSum.of(J s) => FinSum(numOf(s['total']), _nums(s['byType']), _nums(s['byCategory']));

  /// নামানো তালিকা থেকে একই নিয়মে হিসাব
  factory FinSum.from(List<J> list, String value) {
    final t = <String, double>{}, c = <String, double>{};
    var total = 0.0;
    for (final i in list) {
      final v = numOf(i[value]);
      total += v;
      if (truthy(i['type'])) t.update('${i['type']}', (x) => x + v, ifAbsent: () => v);
      if (truthy(i['catagory'])) c.update('${i['catagory']}', (x) => x + v, ifAbsent: () => v);
    }
    return FinSum(total, t, c);
  }

  static Map<String, double> _nums(Object? m) => {for (final e in mapOf(m).entries) e.key: numOf(e.value)};

  final double total;
  final Map<String, double> type, cat;

  double t(String k) => type[k] ?? 0;
  double others(List<String> fixed) => total - fixed.fold(0, (s, k) => s + t(k));
}

class FinTile {
  const FinTile(this.label, this.value, {this.allOnly = false});

  final String label;
  final double Function(FinSum s) value;

  /// শুধু "সব" বাছাই থাকলে নথিতে যায়
  final bool allOnly;
}

class FinKind {
  const FinKind({required this.title, required this.person, required this.path, required this.keys, required this.cats, required this.tiles, required this.add});

  final String title, person, path;

  /// তারিখ, নাম, বিবরণ, টাকা
  final (String, String, String, String) keys;
  final Map<String, String> cats;
  final List<FinTile> tiles;
  final AddKind add;
}

class AddKind {
  const AddKind({required this.title, required this.sub, required this.create, required this.cats, required this.types, required this.person, required this.save});

  final String title, sub, create, person, save;
  final Map<String, String> cats, types;
}

const _earnFixed = ['cada', 'dhak', 'jomi', 'extraPujaMoney', 'pujaCada'];
const _spendFixed = ['bidhut', 'tv', 'onudan', 'festival', 'bank'];

final earnKind = FinKind(
  title: 'গ্রাম এবং ক্লাবের আয়ের বিবরণ',
  person: 'জমাদানকারী',
  path: '/api/v1/earns',
  keys: ('earnDate', 'senderName', 'earnDetails', 'earnValue'),
  cats: const {'': 'সব', 'village': 'গ্রাম', 'rbc': 'ক্লাব'},
  tiles: [
    FinTile('ক্লাবের আয়', (s) => s.total - (s.cat['village'] ?? 0), allOnly: true),
    FinTile('গ্রামের আয়', (s) => s.total - (s.cat['rbc'] ?? 0), allOnly: true),
    FinTile('পূজার চাঁদা', (s) => s.t('pujaCada')),
    FinTile('মাসিক চাঁদা', (s) => s.t('cada')),
    FinTile('ঢাকের দক্ষিণা', (s) => s.t('dhak')),
    FinTile('জমি লিজ বাবদ', (s) => s.t('jomi')),
    FinTile('পূজার অতিরিক্ত', (s) => s.t('extraPujaMoney')),
    FinTile('অন্যান্য', (s) => s.others(_earnFixed)),
  ],
  add: const AddKind(
    title: 'আয় যুক্ত করুন',
    sub: 'ক্লাব বা গ্রামের নতুন আয় লিখুন',
    create: '/api/v1/earns/create-earns',
    cats: {'rbc': 'ক্লাব', 'village': 'গ্রাম'},
    types: {'cada': 'মাসিক চাঁদা', 'dhak': 'ঢাকের দক্ষিণা', 'jomi': 'জমির অর্থ', 'extraPujaMoney': 'পূজার অতিরিক্ত অর্থ', 'pujaCada': 'পূজার চাঁদা', 'others': 'অন্যান্য'},
    person: 'জমাদানকারীর নাম',
    save: 'আয় সংরক্ষণ করুন',
  ),
);

final spendKind = FinKind(
  title: 'গ্রাম এবং ক্লাবের ব্যয়ের বিবরণ',
  person: 'ব্যয়কারী',
  path: '/api/v1/spends',
  keys: ('spendDate', 'spenderName', 'spendDetails', 'spendValue'),
  cats: const {'': 'সব', 'village': 'গ্রাম', 'rbc': 'ক্লাব', 'bank': 'ব্যাংক'},
  tiles: [
    FinTile('মোট ব্যয়', (s) => s.total - s.t('bank')),
    FinTile('ব্যাংকে জমা', (s) => s.t('bank')),
    FinTile('বিদ্যুৎ বিল', (s) => s.t('bidhut')),
    FinTile('টিভি মেরামত', (s) => s.t('tv')),
    FinTile('উৎসব আয়োজনে', (s) => s.t('festival')),
    FinTile('অনুদান', (s) => s.t('onudan')),
    FinTile('অন্যান্য', (s) => s.others(_spendFixed)),
  ],
  add: const AddKind(
    title: 'ব্যয় যুক্ত করুন',
    sub: 'ক্লাব বা গ্রামের নতুন ব্যয় লিখুন',
    create: '/api/v1/spends/create-spends',
    cats: {'rbc': 'ক্লাব', 'village': 'গ্রাম', 'bank': 'ব্যাংকে জমা'},
    types: {'bidhut': 'বিদ্যুৎ বিল', 'tv': 'টিভি মেরামত', 'onudan': 'অনুদান', 'festival': 'উৎসব আয়োজন', 'bank': 'ব্যাংকে জমা', 'others': 'অন্যান্য'},
    person: 'ব্যয়কারীর নাম',
    save: 'ব্যয় সংরক্ষণ করুন',
  ),
);

class FinanceList extends StatefulWidget {
  const FinanceList(this.kind, {super.key});

  final FinKind kind;

  @override
  State<FinanceList> createState() => _FinanceListState();
}

class _FinanceListState extends State<FinanceList> {
  FinKind get kind => widget.kind;
  final _paging = Paging(sort: 'date', filters: {'search': ''});

  List<(String, double)> _lines(FinSum s, String cat) {
    final all = [for (final t in kind.tiles) if (cat.isEmpty || !t.allOnly) (t.label, t.value(s))];
    return [for (final (i, x) in all.indexed) if (i == 0 || x.$2 != 0) x];
  }

  Future<List<J>> _all(Paging p, String from, String to) => fetchAll(kind.path, {'search': p.f('search'), 'q': p.q, 'from': from, 'to': to, 'sort': 'date', 'order': 'asc'});

  List<Widget> _exports(Paging p) {
    final cat = p.f('search'), name = cat.isEmpty ? '' : kind.cats[cat]!;
    final title = cat.isEmpty ? kind.title : '${kind.title} (শুধু $name)';
    final (date, person, details, value) = kind.keys;
    return [
      PadButton(
        title: title,
        note: name,
        from: p.from,
        to: p.to,
        label: 'সারাংশ ডাউনলোড',
        load: (a, b) async {
          final list = await _all(p, a, b), s = FinSum.from(list, value), lines = _lines(s, cat);
          return PadData(
            heading: '$title — সারাংশ',
            cols: const [PadCol('#'), PadCol('বিবরণ'), PadCol('পরিমাণ', right: true)],
            rows: [for (final (i, x) in lines.indexed) [bn(i + 1), x.$1, taka(x.$2)]],
            rowClass: const ['hl'],
            totals: ['', 'মোট এন্ট্রি ${bn(list.length)}টি', taka(s.total)],
          );
        },
      ),
      PadButton(
        title: title,
        note: name,
        from: p.from,
        to: p.to,
        load: (a, b) async {
          final list = await _all(p, a, b), s = FinSum.from(list, value);
          return PadData(
            heading: title,
            summary: [for (final (i, x) in _lines(s, cat).indexed) (x.$1, taka(x.$2), i == 0 ? 'hl' : '')],
            cols: [const PadCol('#'), const PadCol('তারিখ', nowrap: true), PadCol(kind.person, nowrap: true), const PadCol('বিবরণ'), const PadCol('পরিমাণ', right: true)],
            rows: [for (final (i, x) in list.indexed) [bn(i + 1), dateBn(x[date], Df.dMLy), str(x[person]), str(x[details]), taka(x[value])]],
            totals: ['', '', '', 'মোট', taka(s.total)],
            running: [for (final x in list) numOf(x[value])],
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final (date, person, details, value) = kind.keys;
    return PagedView(
      paging: _paging,
      load: (p) => call('GET', '${kind.path}/?${p.query}'),
      hint: 'নাম, বিবরণ বা ধরন দিয়ে খুঁজুন',
      unit: 'টি এন্ট্রি',
      empty: 'কোনো এন্ট্রি পাওয়া যায়নি',
      sorts: [('date', 'তারিখ', 'পুরনো আগে', 'নতুন আগে'), ('value', 'পরিমাণ', ascText, descText), ('person', kind.person, 'অ থেকে হ', 'হ থেকে অ'), ('created', 'যোগ করার সময়', 'পুরনো আগে', 'নতুন আগে')],
      filters: (p, set) => segmented(kind.cats, p.f('search'), (v) => set(() => p.filters['search'] = v)),
      exports: _exports,
      head: (data, ready) {
        final s = FinSum.of(mapOf(data['summary']));
        return [
          Head(kind.title, sub: '${_paging.active ? 'ফিল্টার অনুযায়ী ' : ''}মোট ${taka(s.total)} · ${bn(data['total'])} টি এন্ট্রি'),
          hScroll([for (final t in kind.tiles) SizedBox(width: 132, child: statTile(t.label, ready ? taka(t.value(s)) : '…'))], gap: 10),
          gapH(14),
        ];
      },
      rows: (items, _, __) => rowsCard([
        for (final (i, x) in items.indexed)
          stackRow(i: i, title: str(x[person]), end: T(taka(x[value]), s: 14, w: 600), sub: joinParts([dateBn(x[date], Df.dMLy), x[details]])),
      ]),
    );
  }
}

/// বোতামের মতো বাছাই
Widget choice(String label, Map<String, String> options, String value, ValueChanged<String> onChange) => field(
      label,
      wr([
        for (final o in options.entries)
          Tap(
            onTap: () => onChange(o.key),
            child: box(T(o.value, s: 14, w: 600, c: o.key == value ? Colors.white : C.ink), bg: o.key == value ? C.solid : null, bd: o.key == value ? C.solid : C.line, r: 12, p: pd(14, 8)),
          ),
      ], gap: 8),
    );

class AddEntry extends StatefulWidget {
  const AddEntry(this.kind, {super.key});

  final FinKind kind;

  @override
  State<AddEntry> createState() => _AddEntryState();
}

class _AddEntryState extends State<AddEntry> {
  static const _custom = '__custom';

  String _cat = '', _type = '', _own = '', _date = todayIso(), _person = '', _details = '', _amount = '';
  List<String> _used = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadUsed();
  }

  /// আগে হাতে লেখা ধরনগুলোও বোতাম হিসেবে দেখায়
  Future<void> _loadUsed() async {
    try {
      final data = mapOf(await call('GET', '${widget.kind.path}/?page=1&limit=5'));
      final types = mapOf(mapOf(data['summary'])['byType']).keys.map((t) => t.trim()).where((t) => t.isNotEmpty && !widget.kind.add.types.containsKey(t));
      if (mounted) setState(() => _used = types.toSet().take(12).toList());
    } catch (_) {}
  }

  Future<void> _save() async {
    final a = widget.kind.add, value = numOf(_amount);
    final type = _type == _custom ? _own.trim().replaceAll(RegExp(r'\s+'), ' ') : _type;
    if (_cat.isEmpty || type.isEmpty) return notifyError(_type == _custom ? 'নতুন ধরনের নাম লিখুন' : 'ক্যাটাগরি ও ধরন নির্বাচন করুন');
    if (type.length > 40) return notifyError('ধরনের নাম ৪০ অক্ষরের মধ্যে লিখুন');
    if (value <= 0) return notifyError('সঠিক টাকার পরিমাণ লিখুন');
    final (date, person, details, money) = widget.kind.keys;
    setState(() => _busy = true);
    try {
      await call('POST', a.create, {date: _date, person: _person.trim(), details: _details.trim(), money: value, 'catagory': _cat, 'type': type});
      notifySuccess('সংরক্ষণ হয়েছে');
      _person = _details = _amount = _type = _own = '';
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.kind.add;
    return DashBody(children: [
      Head(a.title, sub: a.sub),
      formCard([
        choice('ক্যাটাগরি', a.cats, _cat, (v) => setState(() => _cat = v)),
        choice('ধরন', {...a.types, for (final t in _used) t: t, _custom: '+ নিজে লিখুন'}, _type, (v) => setState(() => _type = v)),
        if (_type == _custom) field('নতুন ধরনের নাম', Input(value: _own, maxLength: 40, autofocus: true, hint: 'যেমন: দান বাক্স, স্পনসর, ভাড়া', onChanged: (v) => _own = v)),
        field('তারিখ', DateInput(value: _date, onChanged: (v) => setState(() => _date = v))),
        field(a.person, Input(value: _person, hint: 'নাম লিখুন', onChanged: (v) => _person = v)),
        field('বিবরণ', Input(value: _details, hint: 'সংক্ষিপ্ত বিবরণ', onChanged: (v) => _details = v)),
        Amount(value: _amount, onChanged: (v) => setState(() => _amount = v)),
        saveBtn(a.save, _save, busy: _busy),
      ], gap: 22),
    ]);
  }
}

const _pujas = {'durga': 'দুর্গাপূজা', 'kali': 'কালীপূজা', 'sorosothi': 'সরস্বতী পূজা', 'chotoro': 'চৈত্র পূজা', 'basto': 'বাস্তু পূজা'};
const _pujaIn = {'vPronami': 'গ্রামের প্রণামী', 'totalGift': 'অনুদান অর্থ', 'govtGift': 'সরকারি অনুদান'};
const _pujaOut = {'protima': 'প্রতিমা', 'birammon': 'ব্রাহ্মণ দক্ষিণা', 'spendPuja': 'পূজা বাবদ', 'prosadh': 'প্রসাদ', 'decoration': 'ডেকোরেশন', 'boxLight': 'বক্স লাইট', 'ancher': 'আনসার', 'otherSpand': 'অন্যান্য'};
const pujaNames = [
  'সুনীল দাস', 'সঞ্জিত দাস', 'প্রশান্ত দাস', 'রতন দাস', 'রনোজ দাস', 'চিত্ত সরকার', 'বৃন্দাবন দাস', 'সুদেব দাস', 'প্রবীর দাস', 'বাদল দাস', 'গৌরঙ্গ রায়', 'মিন্টু হাজরা', 'মিলন দাস', 'ঝন্টু হাজরা', 'বিদ্যুৎ দাস', //
  'নেপাল দাস', 'সঞ্জিত বালা', 'গোবিন্দ দাস', 'অখিল দাস', 'রঞ্জিত দাস', 'নির্মল দাস', 'নিশিকান্ত দাস', 'সমীর দাস', 'কেষ্ট দাস', 'অবণী দাস', 'কেশব দাস', 'সিদ্ধার্থ দাস', 'শিবেন্দ্রনাথ দাস', 'বিপ্লব দাস', 'শেফালী দাস', //
];

String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');

/// ওয়েবের তালিকার মতোই HTML: "নাম = টাকা"
String pronamiHtml(List<(String, String)> rows) =>
    '<ol>${[for (final (n, v) in rows) if (n.trim().isNotEmpty) '<li><strong>${_esc(n.trim())} = ${_esc(v.trim())}</strong></li>'].join()}</ol>';

class PujaForm extends StatefulWidget {
  const PujaForm({super.key});

  @override
  State<PujaForm> createState() => _PujaFormState();
}

class _PujaFormState extends State<PujaForm> {
  String _title = '', _year = todayIso().substring(0, 4), _cat = '';
  Map<String, String> _money = {};
  List<(String, String)> _names = [for (final n in pujaNames) (n, '')];
  bool _busy = false;

  double _sum(Map<String, String> of) => of.keys.fold(0, (s, k) => s + numOf(_money[k]));

  Future<void> _save() async {
    if (_title.trim().isEmpty || _cat.isEmpty) return notifyError('শিরোনাম, বছর ও ক্যাটাগরি নির্বাচন করুন');
    setState(() => _busy = true);
    try {
      await call('POST', '/puja/parbon/create', {
        'title': _title.trim(),
        'catagory': _cat,
        'selectYear': _year,
        'pronami': pronamiHtml(_names),
        'income': [for (final k in _pujaIn.keys) {k: numOf(_money[k])}],
        'spend': [for (final k in _pujaOut.keys) {k: numOf(_money[k])}],
      });
      notifySuccess('পূজার হিসাব যুক্ত হয়েছে');
      _title = _cat = '';
      _money = {};
      _names = [for (final n in pujaNames) (n, '')];
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _part(String title, Color c, Map<String, String> keys) => formCard([
        T(title, s: 17, lh: 26, w: 700, c: c),
        grid([
          for (final e in keys.entries)
            field(e.value, Input(key: ValueKey(e.key), value: _money[e.key] ?? '', number: true, allow: moneyChars, hint: '০', align: TextAlign.right, onChanged: (v) => setState(() => _money[e.key] = v))),
        ], gap: 12, run: 14),
      ], gap: 14);

  @override
  Widget build(BuildContext context) {
    final income = _sum(_pujaIn), spend = _sum(_pujaOut), left = income - spend;
    final given = _names.fold<double>(0, (s, x) => s + numOf(x.$2));
    Widget line(String l, String v, {Color? c, double s = 14}) => hs([ex(T(l, s: s)), T(v, s: s, w: 700, c: c)]);
    return DashBody(children: [
      const Head('পূজার হিসাব যুক্ত করুন', sub: 'আয়, ব্যয় ও প্রণামীর তালিকা — মোট হিসাব নিজে থেকেই হবে'),
      vs([
        formCard([
          field('শিরোনাম', Input(value: _title, hint: 'যেমন: শ্রী শ্রী দুর্গাপূজা', onChanged: (v) => _title = v)),
          field('বছর', Pick(value: _year, onChange: (v) => setState(() => _year = v), options: [for (var y = 2015; y <= 2040; y++) Opt(bnDigits(y), value: '$y')])),
          field('ক্যাটাগরি', Pick(value: _cat, hint: 'নির্বাচন করুন', onChange: (v) => setState(() => _cat = v), options: [for (final e in _pujas.entries) Opt(e.value, value: e.key)])),
        ], gap: 16),
        _part('আয়', C.success, _pujaIn),
        _part('ব্যয়', C.danger, _pujaOut),
        formCard([
          hs([ex(T('গ্রামবাসীর প্রণামীর তালিকা', s: 17, lh: 26, w: 700)), if (given > 0) T('মোট ${taka(given)}', s: 13, w: 600, c: C.success)]),
          vs([
            for (final (i, (n, v)) in _names.indexed)
              hs([
                SizedBox(width: 24, child: T('${bn(i + 1)}.', s: 13, c: C.muted)),
                ex(Input(value: n, hint: 'নাম', p: pd(10, 8), style: ts(14, lh: 20), onChanged: (x) => setState(() => _names[i] = (x, _names[i].$2))), 3),
                ex(Input(value: v, hint: 'টাকা', p: pd(10, 8), style: ts(14, lh: 20, w: 600), align: TextAlign.right, onChanged: (x) => setState(() => _names[i] = (_names[i].$1, x))), 2),
                IconBtn(onTap: () => setState(() => _names.removeAt(i)), icon: 'close', iconSize: 14, size: 28, label: 'বাদ দিন'),
              ], gap: 6),
          ], gap: 6),
          Btn.soft('নাম যোগ করুন', icon: 'plus', iconSize: 16, onTap: () => setState(() => _names.add(('', '')))),
        ], gap: 12),
        formCard([
          T('সারসংক্ষেপ', s: 17, lh: 26, w: 700),
          vs([
            line('মোট আয়', taka(income), c: C.success),
            line('মোট ব্যয়', taka(spend), c: C.danger),
            box(line(left >= 0 ? 'উদ্বৃত্ত' : 'ঘাটতি', taka(left.abs()), s: 16), border: topLine(), p: po(t: 8)),
          ], gap: 8),
          T('বাংলা বা ইংরেজি — যেকোনো সংখ্যায় লিখতে পারবেন (১,২৫০ বা 1250)।', s: 12, c: C.muted),
          saveBtn('হিসাব সংরক্ষণ করুন', _save, busy: _busy),
        ], gap: 16),
      ], gap: 24),
    ]);
  }
}
