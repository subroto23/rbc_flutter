import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/members.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';

/*
 * কার্যক্রমের ইতিহাস (কে, কখন, কী করেছে) ও মুছে ফেলা তথ্য ফেরানো। শুধু সুপার অ্যাডমিন; সার্ভারও তা যাচাই করে।
 */

const _actTone = {'যোগ': 'success', 'এডিট': 'accent', 'মোছা': 'danger'};
const _actName = {'read': 'দেখা', 'create': 'যোগ', 'update': 'এডিট', 'delete': 'মোছা'};
const _moneyAreas = ['আয়', 'ব্যয়', 'মাসিক চাঁদা', 'বকেয়া', 'পূজার প্রণামী', 'পূজার হিসাব'];
const _field = {
  'earnDate': 'তারিখ', 'spendDate': 'তারিখ', 'date': 'তারিখ', 'senderName': 'জমাদানকারী', 'spenderName': 'ব্যয়কারী', 'name': 'নাম', //
  'earnDetails': 'বিবরণ', 'spendDetails': 'বিবরণ', 'details': 'বিবরণ', 'note': 'নোট', 'earnValue': 'টাকা', 'spendValue': 'টাকা', 'amount': 'টাকা', //
  'catagory': 'ক্যাটাগরি', 'category': 'ক্যাটাগরি', 'type': 'ধরন', 'title': 'শিরোনাম', 'role': 'মূল রোল', 'extraRoles': 'বাড়তি রোল', 'permissions': 'অনুমতি', //
  'description': 'বিবরণ', 'email': 'ই-মেইল', 'month': 'মাস', 'months': 'মাস', 'mobile': 'মোবাইল', 'url': 'লিংক',
};
const _hidden = {'_id', 'createdAt', 'updatedAt', 'createdBy', 'updatedBy', 'builtIn', 'slug'};
const _cat = {'rbc': 'ক্লাব', 'village': 'গ্রাম', 'bank': 'ব্যাংক'};
const _type = {
  'cada': 'মাসিক চাঁদা', 'dhak': 'ঢাকের দক্ষিণা', 'jomi': 'জমির অর্থ', 'extraPujaMoney': 'পূজার অতিরিক্ত অর্থ', 'pujaCada': 'পূজার চাঁদা', 'others': 'অন্যান্য', //
  'bidhut': 'বিদ্যুৎ বিল', 'tv': 'টিভি মেরামত', 'onudan': 'অনুদান', 'festival': 'উৎসব আয়োজন', 'bank': 'ব্যাংকে জমা',
};

String _show(String k, Object? v) {
  if (v == null || v == '') return '—';
  if (v is List) return v.isEmpty ? '—' : v.map((x) => x is Map ? jsonEncode(x) : '$x').join(', ');
  if (v is Map) return jsonEncode(v);
  if (k == 'catagory' || k == 'category') return _cat[v] ?? '$v';
  if (k == 'type') return _type[v] ?? '$v';
  if (v is num && RegExp(r'Value$|^amount$').hasMatch(k)) return '${bn(v)} টাকা';
  return '$v';
}

(List<String>, List<String>) _diff(List<String> a, List<String> b) => ([for (final x in b) if (!a.contains(x)) x], [for (final x in a) if (!b.contains(x)) x]);

bool _isRoleDef(J e) => str(e['path']).contains('/api/v1/roles');
bool _isAccess(J e) => (_isRoleDef(e) || str(e['path']).contains('/api/auth/user/update')) && (e['before'] != null || e['after'] != null);

/// পুরোনো রেকর্ডে target ছিল না; নোট থেকে নাম নেওয়া হয়
String _target(J e) {
  final t = mapOf(e['target']);
  for (final x in [t['name'], t['email'], str(e['note']).replaceFirst(RegExp(r'-এর রোল/অনুমতি পরিবর্তন$'), '')]) {
    if (truthy(x)) return '$x';
  }
  return 'ব্যবহারকারী';
}

/// রোল ও অনুমতির নাম জানা থাকলে বোঝার মতো ভাষায়
class ActivityNames {
  const ActivityNames([this.areas = const [], this.roles = const {}]);

  final List<J> areas;
  final Map<String, String> roles;

  List<(String, String)> byArea(List<String> keys) {
    final known = [for (final r in areas) str(r['key'])], map = <String, List<String>>{};
    int at(String k) => known.indexOf(k.split(':').first) < 0 ? 99 : known.indexOf(k.split(':').first);
    for (final k in [...keys]..sort((a, b) => at(a).compareTo(at(b)))) {
      final i = known.indexOf(k.split(':').first), act = k.split(':').last;
      map.putIfAbsent(i < 0 ? k.split(':').first : str(areas[i]['label']), () => []).add(_actName[act] ?? act);
    }
    return [for (final e in map.entries) (e.key, e.value.join(', '))];
  }

  String role(String id, J before, J after) {
    for (final m in [after, before]) {
      final i = keysOf(m['extraRoles']).indexOf(id), names = keysOf(m['extraRoleNames']);
      if (i >= 0 && i < names.length && truthy(names[i])) return names[i];
    }
    return roles[id] ?? 'অজানা রোল';
  }

  /// নামের নিচের এক লাইন
  String summary(J e) {
    if (!_isAccess(e) || _isRoleDef(e)) return truthy(e['note']) ? str(e['note']) : str(mapOf(e['actor'])['email']);
    final x = mapOf(e['before']), y = mapOf(e['after']);
    final (r1, r0) = y['extraRoles'] is List ? _diff(keysOf(x['extraRoles']), keysOf(y['extraRoles'])) : (const <String>[], const <String>[]);
    final (p1, p0) = y['permissions'] is List ? _diff(keysOf(x['permissions']), keysOf(y['permissions'])) : (const <String>[], const <String>[]);
    String perms(List<String> keys) => [for (final (a, t) in byArea(keys)) '$a ($t)'].join('; ');
    final parts = [
      if (y['role'] != null && y['role'] != x['role']) 'মূল রোল ${roleLabels[y['role']] ?? y['role']}',
      if (r1.isNotEmpty) '+ ${r1.map((i) => role(i, x, y)).join(', ')}',
      if (r0.isNotEmpty) '− ${r0.map((i) => role(i, x, y)).join(', ')}',
      if (p1.isNotEmpty) '+ ${perms(p1)}',
      if (p0.isNotEmpty) '− ${perms(p0)}',
    ];
    return '${_target(e)}: ${parts.isEmpty ? 'কোনো পরিবর্তন নেই' : parts.join(' · ')}';
  }
}

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key, this.finance = false});

  final bool finance;

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  final _paging = Paging(limit: 30, sort: 'at', filters: {'actor': '', 'area': '', 'failed': ''});
  ActivityNames _names = const ActivityNames();
  List<J> _actors = const [];
  List<String> _areas = const [];
  String _open = '';

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    try {
      final (areas, roles) = await loadRoles();
      if (mounted) setState(() => _names = ActivityNames(areas, {for (final r in roles) idOf(r): str(r['name'])}));
    } catch (_) {
      // নাম না পেলে চাবিগুলোই দেখায়
    }
  }

  String _who(J e) {
    final a = mapOf(e['actor']);
    return truthy(a['name']) ? str(a['name']) : str(a['email']);
  }

  Widget _old(String s) => TR([WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: T(s, s: 13.5, c: C.danger, deco: TextDecoration.lineThrough))], s: 13.5);

  Widget _changes(J e) {
    final had = e['before'] != null, gone = e['action'] == 'মোছা', two = had && !gone;
    final x = mapOf(e['before']), y = e['after'] != null ? mapOf(e['after']) : gone ? const <String, dynamic>{} : mapOf(e['body']);
    final rows = [
      for (final k in {...x.keys, ...y.keys})
        if (!_hidden.contains(k) && (e['action'] != 'এডিট' || !had || _show(k, x[k]) != _show(k, y[k]) || y.containsKey(k))) k,
    ];
    if (rows.isEmpty) return T('বিস্তারিত তথ্য নেই।', s: 14, c: C.muted);
    return vs([
      T(two ? 'আগে → পরে' : had ? 'মোছার আগে যা ছিল' : 'যা পাঠানো হয়েছে', s: 12, w: 600, c: C.muted),
      divided([
        for (final k in rows)
          Padding(
            padding: pd(0, 6),
            child: hs([
              SizedBox(width: 92, child: T(_field[k] ?? k, s: 13.5, w: 500)),
              ex(() {
                final a = _show(k, x[k]), b = _show(k, y[k]);
                if (!two) return T(had ? a : b, s: 13.5);
                if (!y.containsKey(k) || a == b) return T(a, s: 13.5);
                return vs([_old(a), T(b, s: 13.5, w: 600, c: C.success)]);
              }()),
            ], gap: 10, x: CrossAxisAlignment.start),
          ),
      ]),
    ], gap: 4);
  }

  Widget _perms(bool add, String title, List<String> keys) {
    if (keys.isEmpty) return const SizedBox.shrink();
    final c = add ? C.success : C.danger;
    return box(
      vs([
        T('${add ? '+' : '−'} $title', s: 14, w: 700, c: c),
        for (final (area, acts) in _names.byArea(keys)) TR([b('$area: '), sp(acts)], s: 13.5),
      ], gap: 4),
      bg: c.withValues(alpha: .06),
      bd: c.withValues(alpha: .35),
      r: 12,
      p: pa(12),
      mg: po(t: 10),
    );
  }

  Widget _access(J e) {
    final x = mapOf(e['before']), y = mapOf(e['after']), act = e['action'];
    if (_isRoleDef(e)) {
      final name = str(truthy(y['name']) ? y['name'] : x['name']), had = keysOf(x['permissions']);
      final (added, removed) = _diff(act == 'যোগ' ? const [] : had, act == 'মোছা' ? const [] : y['permissions'] is List ? keysOf(y['permissions']) : had);
      return vs([
        T(
          act == 'যোগ'
              ? 'নতুন রোল তৈরি হয়েছে: $name'
              : act == 'মোছা'
                  ? 'রোল মুছে ফেলা হয়েছে: $name। যাদের এই রোল ছিল, তারা এর অনুমতিগুলো হারিয়েছেন।'
                  : 'রোল এডিট হয়েছে: $name${truthy(x['name']) && x['name'] != name ? ' (আগের নাম: ${x['name']})' : ''}',
          s: 14,
        ),
        _perms(true, act == 'যোগ' ? 'এই রোলের অনুমতি' : 'রোলে যোগ হয়েছে', added),
        _perms(false, act == 'মোছা' ? 'যে অনুমতিগুলো ছিল' : 'রোল থেকে সরানো হয়েছে', removed),
        if (added.isEmpty && removed.isEmpty && act == 'এডিট') T('অনুমতিতে কোনো পরিবর্তন হয়নি, শুধু নাম বা বিবরণ বদলেছে।', s: 14, c: C.muted),
      ]);
    }
    final (r1, r0) = y['extraRoles'] is List ? _diff(keysOf(x['extraRoles']), keysOf(y['extraRoles'])) : (const <String>[], const <String>[]);
    final (p1, p0) = y['permissions'] is List ? _diff(keysOf(x['permissions']), keysOf(y['permissions'])) : (const <String>[], const <String>[]);
    final moved = y['role'] != null && y['role'] != x['role'];
    String label(Object? r) => truthy(r) ? roleLabels[r] ?? '$r' : '—';
    String names(List<String> ids) => ids.map((i) => _names.role(i, x, y)).join(', ');
    return vs([
      TR([b(_target(e)), sp('-এর অ্যাক্সেস বদলানো হয়েছে।')], s: 14),
      gapH(4),
      TR([sp('মূল রোল: '), if (moved) ...[sp('${label(x['role'])} → '), b(label(y['role']), c: C.success)] else ...[b(label(x['role'])), sp(' (বদলায়নি)')]], s: 14),
      if (r1.isNotEmpty) TR([sp('নতুন রোল দেওয়া হয়েছে: '), b(names(r1), c: C.success)], s: 14),
      if (r0.isNotEmpty) TR([sp('রোল সরানো হয়েছে: '), b(names(r0), c: C.danger)], s: 14),
      _perms(true, 'আলাদা করে নতুন অনুমতি দেওয়া হয়েছে', p1),
      _perms(false, 'অনুমতি সরিয়ে নেওয়া হয়েছে', p0),
      if (!moved && r1.isEmpty && r0.isEmpty && p1.isEmpty && p0.isEmpty) T('আগের মতোই সংরক্ষণ করা হয়েছে, কিছু বদলায়নি।', s: 14, c: C.muted),
    ]);
  }

  Widget _row(J e) {
    final id = idOf(e), open = _open == id, actor = mapOf(e['actor']), ok = e['ok'] != false;
    return vs([
      Tap(
        onTap: () => setState(() => _open = open ? '' : id),
        child: Padding(
          padding: pd(14, 11),
          child: vs([
            hs([
              ex(wr([
                chip(str(e['action']), _actTone[e['action']] ?? 'muted'),
                chip(str(e['area']), 'muted'),
                if (!ok) chip(e['status'] == 403 ? 'অনুমতি ছিল না' : 'ব্যর্থ (${bn(numOf(e['status']))})', 'danger'),
              ], gap: 6)),
              T(dateBn(e['at'], Df.dmyt), s: 11.5, c: C.muted),
            ], gap: 8),
            hs([fx(T(_who(e), s: 15, w: 600, max: 1)), T(roleLabels[actor['role']] ?? str(actor['role']), s: 12, c: C.muted)], gap: 8),
            T(_names.summary(e), s: 12.5, lh: 19, c: C.muted, max: open ? null : 2),
          ], gap: 4),
        ),
      ),
      if (open)
        box(
          vs([
            _isAccess(e) ? _access(e) : _changes(e),
            T('করেছেন: ${_who(e)} (${actor['email']})', s: 12, c: C.muted),
            T('${e['method']} ${e['path']}', s: 11, c: C.muted),
          ], gap: 10),
          bg: C.ink.withValues(alpha: .03),
          r: 12,
          p: pa(12),
          mg: po(l: 12, r: 12, b: 12),
        ),
    ]);
  }

  String get _title => widget.finance ? 'আর্থিক পরিবর্তনের ইতিহাস' : 'কার্যক্রমের ইতিহাস';

  @override
  Widget build(BuildContext context) => PagedView(
        paging: _paging,
        load: (p) async {
          final data = mapOf(await call('GET', '/api/v1/audit?${p.query}${widget.finance ? '&finance=1' : ''}'));
          _actors = maps(data['actors']);
          _areas = [for (final a in keysOf(data['areas'])) if (!widget.finance || _moneyAreas.contains(a)) a];
          return data;
        },
        hint: 'নাম, ই-মেইল বা বিবরণ',
        unit: 'টি রেকর্ড',
        empty: 'কোনো কার্যক্রম পাওয়া যায়নি',
        emptyText: 'এই সুবিধা চালুর পর থেকে সব পরিবর্তন এখানে জমা হবে।',
        sorts: const [('at', 'সময়', 'পুরনো আগে', 'নতুন আগে')],
        filters: (p, set) => vs([
          hs([
            ex(Pick(value: p.f('actor'), onChange: (v) => set(() => p.filters['actor'] = v), p: pd(12, 11), style: ts(14, lh: 20), minMenu: 240, options: [const Opt('সবাই', value: ''), for (final a in _actors) Opt(truthy(a['name']) ? str(a['name']) : str(a['email']), value: str(a['email']), hint: bn(numOf(a['count'])))])),
            ex(Pick(value: p.f('area'), onChange: (v) => set(() => p.filters['area'] = v), p: pd(12, 11), style: ts(14, lh: 20), minMenu: 200, options: [const Opt('সব বিভাগ', value: ''), for (final a in _areas) Opt(a, value: a)])),
          ], gap: 8),
          Check(value: p.f('failed') == '1', size: 18, label: 'শুধু ব্যর্থ চেষ্টা', onChange: (v) => set(() => p.filters['failed'] = v ? '1' : '')),
        ], gap: 10),
        exports: (p) => [
          PadButton(
            title: _title,
            note: joinParts([p.f('area'), p.f('actor')]),
            from: p.from,
            to: p.to,
            load: (a, b) async {
              final list = await fetchAll('/api/v1/audit', {'q': p.q, ...p.filters, if (widget.finance) 'finance': 1, 'from': a, 'to': b, 'order': 'asc'});
              return PadData(
                cols: const [PadCol('#'), PadCol('সময়'), PadCol('কে'), PadCol('কাজ'), PadCol('বিভাগ'), PadCol('বিবরণ'), PadCol('ফল')],
                rows: [for (final (i, e) in list.indexed) [bn(i + 1), dateBn(e['at'], Df.dmyt), _who(e), str(e['action']), str(e['area']), _names.summary(e), e['ok'] != false ? 'সফল' : 'ব্যর্থ (${bn(numOf(e['status']))})']],
              );
            },
          ),
        ],
        head: (_, __) => [Head(_title, sub: widget.finance ? 'আয়, ব্যয়, চাঁদা, বকেয়া ও প্রণামীতে কে কখন কী যোগ, এডিট বা মুছেছে। আগের ও পরের মান সহ।' : 'কে কখন কী যোগ, এডিট বা মুছেছে। সারিতে চাপ দিলে বিস্তারিত দেখাবে।')],
        rows: (items, _, __) => rowsCard([for (final e in items) _row(e)]),
      );
}

/// মুছে ফেলা বা এডিটের আগের তথ্য ফেরানো
class TrashTab extends StatefulWidget {
  const TrashTab({super.key});

  @override
  State<TrashTab> createState() => _TrashTabState();
}

class _TrashTabState extends State<TrashTab> {
  final _paging = Paging(filters: {});
  final _list = GlobalKey<PagedViewState>();
  String _kind = 'delete', _busy = '';
  bool _old = false;

  Future<dynamic> _load(Paging p) async {
    try {
      return await call('GET', '/api/v1/trash?${queryOf({'kind': _kind, 'q': p.q, 'page': p.page, 'limit': p.limit})}');
    } on DioException catch (e) {
      if (e.response?.statusCode != 404) rethrow;
      if (mounted) setState(() => _old = true);
      return const {'items': [], 'total': 0, 'pages': 1};
    }
  }

  Future<void> _restore(J r) async {
    final ok = await confirmAction(
      title: 'তথ্যটি ফিরিয়ে আনবেন?',
      text: r['kind'] == 'edit' ? 'এখনকার লেখার জায়গায় আগের লেখা বসবে। এখনকার লেখাও এই তালিকায় থেকে যাবে।' : 'তথ্যটি আগের জায়গায় ফিরে যাবে।',
      confirmText: 'হ্যাঁ, ফিরিয়ে আনুন',
      danger: false,
    );
    if (!ok) return;
    setState(() => _busy = idOf(r));
    try {
      final res = mapOf(await call('POST', '/api/v1/trash/${idOf(r)}/restore', {}));
      notifySuccess(truthy(res['message']) ? str(res['message']) : 'ফিরিয়ে আনা হয়েছে');
      await _list.currentState?.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Widget _row(J r) {
    final by = mapOf(r['by']);
    return Padding(
      padding: pd(14, 12),
      child: vs([
        hs([chip(str(r['area']), 'muted'), ex(T(dateBn(r['at'], Df.dmyt), s: 12, c: C.muted, align: TextAlign.right))], gap: 8),
        TR([b(truthy(r['label']) ? str(r['label']) : 'নাম নেই'), if (r['amount'] != null) sp('  ${bn(numOf(r['amount']))} টাকা')], s: 15),
        hs([
          ex(T('${r['kind'] == 'edit' ? 'এডিট' : 'মুছেছেন'}: ${truthy(by['name']) ? by['name'] : by['email'] ?? ''}', s: 12.5, c: C.muted)),
          truthy(r['restoredAt']) ? chip('ফেরানো হয়েছে', 'success') : Btn.soft(_busy == idOf(r) ? 'ফিরছে…' : 'ফিরিয়ে আনুন', icon: 'undo', iconSize: 15, s: 13, p: pd(12, 8), busy: _busy == idOf(r), onTap: () => _restore(r)),
        ], gap: 8),
      ], gap: 6),
    );
  }

  @override
  Widget build(BuildContext context) => PagedView(
        key: _list,
        paging: _paging,
        load: _load,
        hint: 'নাম, শিরোনাম বা কে মুছেছেন',
        unit: 'টি তথ্য',
        dates: false,
        empty: _old ? 'সার্ভার হালনাগাদ হলে চালু হবে' : 'এখানে কিছু নেই',
        emptyText: _old ? 'মুছে ফেলা তথ্য ফেরানোর সুবিধা সার্ভারের নতুন ভার্সনে আছে। সার্ভার ডিপ্লয় হলেই এখানে তালিকা আসবে।' : 'এই সুবিধা চালুর পর থেকে মুছে ফেলা তথ্য এখানে জমা হবে।',
        filters: (p, set) => segmented(const {'delete': 'মুছে ফেলা তথ্য', 'edit': 'এডিটের আগের লেখা'}, _kind, (v) => set(() => _kind = v)),
        head: (_, __) => const [Head('মুছে ফেলা তথ্য', sub: 'কেউ কিছু মুছলে তার কপি এখানে থাকে। ভুল করে মুছলে এখান থেকে ফিরিয়ে আনুন।')],
        rows: (items, _, __) => rowsCard([for (final r in items) _row(r)]),
      );
}
