import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

/*
 * গ্রামবাসী: তালিকা, নতুন ব্যক্তি, এডিট, স্পাউস ও সন্তান যোগ। ব্যক্তিগত তথ্য, তাই শুধু অনুমতি থাকলে দেখা যায়।
 */

const _genders = {'Male': 'পুরুষ', 'Female': 'নারী'};
/// 'male', 'Male' দুভাবেই রাখা আছে
String genderOf(J p) => switch (str(p['gender']).toLowerCase()) { 'male' => 'Male', 'female' => 'Female', final g => g };
const _bloods = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

/// আইডির ভেতরের সময় থেকে যোগ করার দিন
String addedDay(String id) {
  final t = id.length < 8 ? null : int.tryParse(id.substring(0, 8), radix: 16);
  return t == null ? '' : isoDay(dhaka(DateTime.fromMillisecondsSinceEpoch(t * 1000, isUtc: true)));
}

/// খোঁজা, তারিখ, সাজানো ও পাতা ভাগ ফোনেই হয়; সার্ভার পুরো তালিকা একবারে দেয়
List<J> sortPeople(List<J> all, Paging p, {String? from, String? to}) {
  final q = p.q.toLowerCase(), a = from ?? p.from, z = to ?? p.to, dir = p.order == 'asc' ? 1 : -1;
  final list = [
    for (final x in all)
      if ((q.isEmpty || ['name', 'mobile', 'occupation', 'bloodGroup'].any((k) => str(x[k]).toLowerCase().contains(q))) && (a.isEmpty || addedDay(idOf(x)).compareTo(a) >= 0) && (z.isEmpty || addedDay(idOf(x)).compareTo(z) <= 0)) x,
  ];
  String key(J x) => p.sort == 'created' ? idOf(x) : str(x['name']);
  return list..sort((x, y) => key(x).compareTo(key(y)) * dir);
}

/// তালিকা থেকে একজন বাছাই; লেখা মুছে দিলে বাছাইও মুছে যায়
class PersonPick extends StatelessWidget {
  const PersonPick({super.key, required this.label, required this.people, required this.value, required this.onChange, this.hint = 'নাম লিখে খুঁজুন', this.gender, this.exclude = '', this.opt});

  final String label, value, hint, exclude;
  final List<J> people;
  final ValueChanged<String> onChange;
  final String? gender, opt;

  @override
  Widget build(BuildContext context) => field(
        label,
        Combo(
          value: people.where((p) => idOf(p) == value).map((p) => str(p['name'])).firstOrNull ?? '',
          hint: hint,
          options: [
            for (final p in people)
              if (idOf(p) != exclude && (gender == null || genderOf(p) == gender))
                Opt(str(p['name']), value: idOf(p), hint: joinParts([_genders[genderOf(p)], p['occupation'], p['mobile']])),
          ],
          onChange: (text, o) {
            if (o != null) return onChange(o.value);
            if (text.trim().isEmpty) return onChange('');
            notifyError('তালিকা থেকে নাম বাছাই করুন');
          },
        ),
        opt: opt,
      );
}

class VillagersTab extends StatefulWidget {
  const VillagersTab({super.key, required this.me});

  final Me me;

  @override
  State<VillagersTab> createState() => _VillagersTabState();
}

class _VillagersTabState extends State<VillagersTab> {
  final _paging = Paging(sort: 'name', order: 'asc');
  final _list = GlobalKey<PagedViewState>();
  List<J> _all = const [];
  String _open = '', _sheet = '';
  J _edit = const {};

  String _name(Object? id) => _all.where((p) => idOf(p) == '$id').map((p) => str(p['name'])).firstOrNull ?? '';
  String _names(Object? ids) => [for (final i in ids is List ? ids : const []) _name(i)].where((n) => n.isNotEmpty).join(', ');

  Future<J> _load(Paging p) async {
    final res = mapOf(await call('GET', '/api/v1/village-people'));
    _all = maps(res['data']);
    final list = sortPeople(_all, p), pages = (list.length / p.limit).ceil().clamp(1, 1 << 30);
    final page = p.page.clamp(1, pages);
    return {'items': list.skip((page - 1) * p.limit).take(p.limit).toList(), 'total': list.length, 'pages': pages};
  }

  void _form(String kind, [J person = const {}]) => setState(() {
        _sheet = kind;
        _edit = person;
      });

  void _done() {
    _form('');
    _list.currentState?.reload();
  }

  Future<void> _remove(J p) async {
    if (!await confirmAction(title: 'আপনি কি নিশ্চিত?', text: '${p['name']}-এর তথ্য মুছে যাবে।', confirmText: 'হ্যাঁ, মুছুন', danger: true)) return;
    try {
      await call('DELETE', '/api/v1/village-people/${idOf(p)}');
      notifySuccess('মুছে ফেলা হয়েছে');
      await _list.currentState?.reload();
    } catch (e) {
      notifyError(e);
    }
  }

  Widget _row(J p) {
    final id = idOf(p), open = _open == id, father = _name(p['fatherId']);
    return vs([
      Padding(
        padding: po(l: 12, r: 4),
        child: hs([
          ex(Tap(
            onTap: () => setState(() => _open = open ? '' : id),
            child: Padding(
              padding: pd(0, 9),
              child: hs([
                truthy(p['profileImage']) ? ClipOval(child: SizedBox(width: 38, height: 38, child: FitImage(p['profileImage']))) : avatar(str(p['name']), size: 38),
                ex(vs([
                  T(str(p['name']), s: 15, w: 600, max: 1),
                  if (joinParts([if (father.isNotEmpty) 'পিতা: $father', p['mobile'], p['occupation']]) case final sub when sub.isNotEmpty) T(sub, s: 12, c: C.muted, max: 1),
                ])),
                if (truthy(p['bloodGroup'])) chip(str(p['bloodGroup']), 'danger'),
              ], gap: 10),
            ),
          )),
          if (widget.me.can('villagers:update')) IconBtn(onTap: () => _form('person', p), icon: 'edit', iconSize: 16, size: 38, c: C.brand, label: '${p['name']}: এডিট'),
          if (widget.me.can('villagers:delete')) IconBtn(onTap: () => _remove(p), icon: 'trash', iconSize: 16, size: 38, c: C.danger, label: '${p['name']}: মুছুন'),
        ], gap: 2),
      ),
      if (open)
        Container(
          decoration: BoxDecoration(color: C.lineA(.15), border: topLine()),
          padding: pd(16, 12),
          child: vs([
            for (final (label, v) in [
              ('লিঙ্গ', _genders[genderOf(p)] ?? ''), ('পিতা', father), ('মাতা', _name(p['motherId'])), ('মোবাইল', str(p['mobile'])), ('হোয়াটসঅ্যাপ', str(p['whatsapp'])), ('ই-মেইল', str(p['email'])), //
              ('ফেসবুক', str(p['facebook'])), ('পেশা', str(p['occupation'])), ('ব্লাড গ্রুপ', str(p['bloodGroup'])), ('এনআইডি', str(p['nid'])), ('জন্ম তারিখ', dateBn(p['dateOfBirth'], Df.dMLy)), //
              ('মৃত্যু তারিখ', dateBn(p['dateOfDeath'], Df.dMLy)), ('স্পাউস', _names(p['spouseIds'])), ('সন্তান', _names(p['childrenIds'])),
            ])
              if (v.isNotEmpty) hs([SizedBox(width: 92, child: T(label, s: 13.5, c: C.muted)), ex(T(v, s: 13.5, w: 500))], gap: 12, x: CrossAxisAlignment.start),
          ], gap: 5),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        PagedView(
          key: _list,
          paging: _paging,
          load: _load,
          hint: 'নাম, মোবাইল, পেশা বা রক্তের গ্রুপ',
          unit: ' জন',
          empty: 'কাউকে পাওয়া যায়নি',
          dates: false,
          sorts: const [('name', 'নাম', 'অ থেকে হ', 'হ থেকে অ'), ('created', 'যোগ করার সময়', 'পুরনো আগে', 'নতুন আগে')],
          exports: (p) => [
            PadButton(
              title: 'গ্রামবাসীর তালিকা',
              load: (a, b) async {
                final list = sortPeople(_all, p, from: a, to: b);
                return PadData(
                  cols: const [PadCol('#'), PadCol('নাম'), PadCol('পিতা'), PadCol('মোবাইল'), PadCol('পেশা'), PadCol('রক্তের গ্রুপ')],
                  rows: [for (final (i, x) in list.indexed) [bn(i + 1), str(x['name']), _name(x['fatherId']), str(x['mobile']), str(x['occupation']), str(x['bloodGroup'])]],
                );
              },
            ),
          ],
          head: (data, _) => [
            Head('আমাদের গ্রামবাসী', sub: 'পরিবার, সন্তান সহ সম্পূর্ণ তথ্য', actions: [
              if (widget.me.can('villagers:create')) Btn('নতুন ব্যক্তি', icon: 'plus', iconSize: 16, onTap: () => _form('person')),
              if (widget.me.can('villagers:update')) ...[
                Btn.soft('স্পাউস', icon: 'heart', iconSize: 16, onTap: () => _form('spouse')),
                Btn.soft('সন্তান', icon: 'users', iconSize: 16, onTap: () => _form('child')),
              ],
            ]),
          ],
          rows: (items, _, __) => rowsCard([for (final p in items) _row(p)]),
        ),
        if (_sheet == 'person') PersonSheet(person: _edit, people: _all, onClose: () => _form(''), onSaved: _done),
        if (_sheet == 'spouse' || _sheet == 'child') RelationSheet(child: _sheet == 'child', people: _all, onClose: () => _form(''), onSaved: _done),
      ]);
}

class PersonSheet extends StatefulWidget {
  const PersonSheet({super.key, required this.person, required this.people, required this.onClose, required this.onSaved});

  final J person;
  final List<J> people;
  final VoidCallback onClose, onSaved;

  @override
  State<PersonSheet> createState() => _PersonSheetState();
}

class _PersonSheetState extends State<PersonSheet> {
  static const _fields = ['name', 'gender', 'fatherId', 'motherId', 'mobile', 'whatsapp', 'facebook', 'email', 'occupation', 'bloodGroup', 'nid', 'profileImage', 'dateOfBirth', 'dateOfDeath'];

  late final Map<String, String> _v = {for (final k in _fields) k: k == 'gender' ? (truthy(widget.person[k]) ? genderOf(widget.person) : 'Male') : str(widget.person[k])};
  bool _busy = false, _uploading = false;

  Future<void> _save() async {
    if (_v['name']!.trim().isEmpty) return notifyError('নাম লিখুন');
    final id = idOf(widget.person), had = widget.person;
    setState(() => _busy = true);
    try {
      await call(id.isEmpty ? 'POST' : 'PUT', '/api/v1/village-people/$id', {
        for (final k in _fields)
          // আগে ছিল না, এখনো নেই: পাঠানো হয় না। এনআইডি সবার কাছে দেখা যায় না, না দেখা তথ্য যেন মুছে না যায়।
          if (!(const {'fatherId', 'motherId', 'nid'}.contains(k) && _v[k]!.isEmpty && !truthy(had[k]))) k: _v[k]!.trim(),
      });
      notifySuccess(id.isEmpty ? 'নতুন ব্যক্তি যুক্ত হয়েছে' : 'তথ্য আপডেট হয়েছে');
      if (mounted) widget.onSaved();
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _photo() async {
    try {
      setState(() => _uploading = true);
      final url = await pickAndUpload(max: 900);
      if (url != null) _v['profileImage'] = url;
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _text(String k, String label, {String hint = '', bool phone = false}) => field(label, Input(value: _v[k]!, hint: hint, phone: phone, onChanged: (v) => _v[k] = v));
  Widget _date(String k, String label) => field(label, DateInput(value: _v[k]!.length > 10 ? isoDay(parseWhen(_v[k]) ?? uiNow()) : _v[k]!, clear: true, max: todayIso(), onChanged: (v) => setState(() => _v[k] = v)));

  @override
  Widget build(BuildContext context) {
    final id = idOf(widget.person), blood = _v['bloodGroup']!;
    return Sheet(
      onClose: widget.onClose,
      title: id.isEmpty ? 'নতুন ব্যক্তি যোগ করুন' : 'তথ্য আপডেট করুন',
      footer: saveBtn(id.isEmpty ? 'সংরক্ষণ করুন' : 'আপডেট করুন', _save, busy: _busy),
      child: vs([
        hs([
          _v['profileImage']!.isEmpty ? avatar(_v['name']!, size: 64, s: 22) : ClipOval(child: SizedBox(width: 64, height: 64, child: FitImage(_v['profileImage']))),
          Btn.soft(_uploading ? 'তোলা হচ্ছে…' : _v['profileImage']!.isEmpty ? 'ছবি দিন' : 'ছবি বদলান', icon: 'image', iconSize: 16, busy: _uploading, onTap: _photo),
          if (_v['profileImage']!.isNotEmpty) IconBtn(onTap: () => setState(() => _v['profileImage'] = ''), icon: 'close', iconSize: 16, size: 38, c: C.danger, label: 'ছবি বাদ দিন'),
        ], gap: 12),
        _text('name', 'নাম *'),
        field('লিঙ্গ', segmented(_genders, _v['gender']!, (v) => setState(() => _v['gender'] = v))),
        PersonPick(label: 'পিতা', people: widget.people, value: _v['fatherId']!, gender: 'Male', exclude: id, onChange: (v) => setState(() => _v['fatherId'] = v)),
        PersonPick(label: 'মাতা', people: widget.people, value: _v['motherId']!, gender: 'Female', exclude: id, onChange: (v) => setState(() => _v['motherId'] = v)),
        _text('mobile', 'মোবাইল', phone: true),
        _text('whatsapp', 'হোয়াটসঅ্যাপ', phone: true),
        _text('email', 'ই-মেইল'),
        _text('facebook', 'ফেসবুক', hint: 'প্রোফাইলের লিংক'),
        _text('occupation', 'পেশা'),
        field('ব্লাড গ্রুপ', Pick(value: blood, hint: 'বাছাই করুন', onChange: (v) => setState(() => _v['bloodGroup'] = v), options: [const Opt('জানা নেই', value: ''), for (final b in {..._bloods, if (blood.isNotEmpty) blood}) Opt(b, value: b)])),
        _text('nid', 'এনআইডি'),
        _date('dateOfBirth', 'জন্ম তারিখ'),
        _date('dateOfDeath', 'মৃত্যু তারিখ'),
      ], gap: 18),
    );
  }
}

/// স্পাউস বা সন্তান যুক্ত করা
class RelationSheet extends StatefulWidget {
  const RelationSheet({super.key, required this.child, required this.people, required this.onClose, required this.onSaved});

  final bool child;
  final List<J> people;
  final VoidCallback onClose, onSaved;

  @override
  State<RelationSheet> createState() => _RelationSheetState();
}

class _RelationSheetState extends State<RelationSheet> {
  String _a = '', _b = '';
  bool _busy = false;

  Future<void> _save() async {
    if (_a.isEmpty || _b.isEmpty) return notifyError(widget.child ? 'অভিভাবক ও সন্তান বাছাই করুন' : 'ব্যক্তি ও স্পাউস বাছাই করুন');
    setState(() => _busy = true);
    try {
      await (widget.child ? call('PUT', '/api/v1/village-people/add-child/$_a', {'childId': _b}) : call('PUT', '/api/v1/village-people/add-spouse/$_a', {'spouseId': _b}));
      notifySuccess(widget.child ? 'সন্তান যুক্ত হয়েছে' : 'স্পাউস যুক্ত হয়েছে');
      if (mounted) widget.onSaved();
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gender = widget.people.where((p) => idOf(p) == _a).map(genderOf).firstOrNull;
    return Sheet(
      onClose: widget.onClose,
      title: widget.child ? 'সন্তান যুক্ত করুন' : 'স্পাউস যুক্ত করুন',
      footer: saveBtn('যুক্ত করুন', _save, busy: _busy),
      child: vs([
        PersonPick(
          label: widget.child ? 'অভিভাবক' : 'ব্যক্তি',
          people: widget.people,
          value: _a,
          onChange: (v) => setState(() {
            _a = v;
            if (!widget.child || _b == v) _b = '';
          }),
        ),
        if (_a.isNotEmpty)
          PersonPick(key: ValueKey(_a), label: widget.child ? 'সন্তান' : 'স্পাউস', people: widget.people, value: _b, exclude: _a, gender: widget.child ? null : gender == 'Male' ? 'Female' : 'Male', onChange: (v) => setState(() => _b = v)),
      ], gap: 18),
    );
  }
}
