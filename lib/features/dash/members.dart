import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';

/*
 * সুপার অ্যাডমিন: ব্যবহারকারী, রোল ও অনুমতি।
 * কে কী করতে পারবে তা সার্ভার ঠিক করে ও প্রতি কাজে যাচাই করে; এখানে শুধু সেটা বদলানোর পর্দা।
 */

const baseRoles = ['user', 'villagers', 'rbc', 'moderator', 'admin'];
const _roleTone = {'admin': 'danger', 'moderator': 'accent', 'rbc': 'brand', 'villagers': 'success'};
const _baseHint = {
  'user': 'শুধু নিজের প্রোফাইল',
  'villagers': 'পোস্ট ও উৎসব লেখা',
  'rbc': 'ক্লাবের সব তথ্য, আয়-ব্যয় দেখা, নিজের চাঁদা',
  'moderator': 'পোস্ট দেখাশোনা ও পূজার প্রণামী',
  'admin': 'সুপার অ্যাডমিন: সব কিছু',
};
const _acts = ['read', 'create', 'update', 'delete'];
const _actLabel = {'read': 'দেখা', 'create': 'যোগ', 'update': 'এডিট', 'delete': 'মোছা'};

List<String> keysOf(Object? v) => [for (final x in v is List ? v : const []) '$x'];
List<String> _actsOf(J r) => keysOf(r['actions']);
String _key(J r, String a) => '${r['key']}:$a';

/// (বিভাগ, "দেখা · যোগ" বা "সব")
List<(String, String)> describePermissions(List<J> areas, List<String> keys) => [
      for (final r in areas)
        if (_actsOf(r).where((a) => keys.contains(_key(r, a))).toList() case final acts when acts.isNotEmpty)
          (str(r['label']), acts.length == _actsOf(r).length ? 'সব' : acts.map((a) => _actLabel[a] ?? a).join(' · ')),
    ];

/// টিক দেওয়া বা তোলার পর অনুমতির নতুন তালিকা: যোগ/এডিট/মোছা দিলে "দেখা"-ও আসে, "দেখা" সরালে বাকিগুলোও যায়
List<String> togglePermission(List<String> value, J area, String action, {required bool on, List<String> locked = const []}) {
  final next = {...value}, acts = _actsOf(area);
  if (on) {
    next.addAll([for (final a in {action, if (acts.contains('read')) 'read'}) if (!locked.contains(_key(area, a))) _key(area, a)]);
  } else {
    next.removeAll(action == 'read' ? acts.map((a) => _key(area, a)) : [_key(area, action)]);
  }
  return [...next];
}

class PermissionPicker extends StatelessWidget {
  const PermissionPicker({super.key, required this.areas, required this.value, required this.onChange, this.locked = const []});

  final List<J> areas;
  final List<String> value, locked;
  final ValueChanged<List<String>> onChange;

  bool _has(String k) => value.contains(k) || locked.contains(k);

  void _apply({Iterable<String> add = const [], Iterable<String> remove = const []}) => onChange([...({...value}..removeAll(remove)..addAll(add.where((k) => !locked.contains(k))))]);

  Widget _tick(J r, String a) {
    if (!_actsOf(r).contains(a)) return T('—', s: 13, c: C.muted.withValues(alpha: .5), align: TextAlign.center);
    final k = _key(r, a), on = _has(k), lock = locked.contains(k);
    return Semantics(
      checked: on,
      enabled: !lock,
      child: Tap(
        onTap: lock ? null : () => onChange(togglePermission(value, r, a, on: !on, locked: locked)),
        label: '${r['label']}: ${_actLabel[a]}',
        child: SizedBox(
          height: 44,
          child: Center(
            child: Opacity(
              opacity: lock ? .5 : 1,
              child: box(on ? Center(child: Ic('check', size: 14, c: Colors.white)) : const SizedBox.shrink(), w: 20, h: 20, r: 5, bg: on ? C.solid : C.surface, bd: on ? C.solid : C.muted.withValues(alpha: .6)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(Widget name, List<Widget> cells) => Padding(padding: po(l: 12, r: 4), child: hs([ex(name), for (final c in cells) SizedBox(width: 42, child: c)]));

  Widget _quick(String text, VoidCallback onTap) => Tap(onTap: onTap, child: box(T(text, s: 12, lh: 18, w: 600, c: C.muted), bg: C.ink.withValues(alpha: .07), r: 99, p: pd(12, 7)));

  @override
  Widget build(BuildContext context) {
    final all = [for (final r in areas) for (final a in _actsOf(r)) _key(r, a)];
    final groups = <String, List<J>>{};
    for (final r in areas) {
      groups.putIfAbsent(str(r['group']), () => []).add(r);
    }
    return vs([
      T('${bn(all.where(_has).length)}/${bn(all.length)}টি অনুমতি', s: 14, c: C.muted),
      wr([
        _quick('শুধু সব দেখা', () => _apply(add: all.where((k) => k.endsWith(':read')))),
        _quick('সব দিন', () => _apply(add: all)),
        _quick('সব বাদ', () => _apply(remove: all)),
      ], gap: 8),
      box(
        vs([
          box(
            _row(Padding(padding: pd(0, 10), child: T('বিভাগ', s: 13, w: 600)), [for (final a in _acts) T(_actLabel[a]!, s: 13, w: 600, align: TextAlign.center), T('সব', s: 12, w: 600, c: C.muted, align: TextAlign.center)]),
            bg: C.surface2,
          ),
          for (final g in groups.entries) ...[
            Container(width: double.infinity, decoration: BoxDecoration(color: C.ink.withValues(alpha: .03), border: topLine()), padding: pd(12, 6), child: T(g.key, s: 12, w: 700, c: C.muted)),
            for (final r in g.value)
              DecoratedBox(
                decoration: BoxDecoration(border: topLine()),
                child: () {
                  final keys = [for (final a in _actsOf(r)) _key(r, a)], full = keys.every(_has);
                  return _row(T(str(r['label']), s: 13.5, lh: 19, w: 500), [
                    for (final a in _acts) _tick(r, a),
                    Tap(
                      onTap: () => full ? _apply(remove: keys) : _apply(add: keys),
                      label: '${r['label']}: ${full ? 'সব বাদ' : 'সব দিন'}',
                      child: SizedBox(height: 44, child: Center(child: T(full ? 'বাদ' : 'সব', s: 12, w: 600, c: full ? C.danger : C.brand))),
                    ),
                  ]);
                }(),
              ),
          ],
        ]),
        bd: C.line,
        r: 12,
        clip: true,
      ),
      if (locked.isNotEmpty) T('ঝাপসা টিকগুলো বাছাই করা রোল থেকে আসছে; সেগুলো বদলাতে রোলটি এডিট করুন।', s: 12, c: C.muted),
    ], gap: 12);
  }
}

/// রোলের তালিকা ও অনুমতির তালিকা
Future<(List<J>, List<J>)> loadRoles() async {
  final d = mapOf(await call('GET', '/api/v1/roles'));
  return (maps(mapOf(d['catalog'])['resources']), maps(d['roles']));
}

/// নতুন রোল বা রোল এডিট; শেষ হলে onDone(id), বাতিলে onDone(null)
class RoleForm extends StatefulWidget {
  const RoleForm({super.key, this.role = const {}, required this.areas, required this.onDone, this.compact = false});

  final J role;
  final List<J> areas;
  final ValueChanged<String?> onDone;
  final bool compact;

  @override
  State<RoleForm> createState() => _RoleFormState();
}

class _RoleFormState extends State<RoleForm> {
  late String _name = str(widget.role['name']), _about = str(widget.role['description']);
  late List<String> _keys = keysOf(widget.role['permissions']);
  bool _busy = false;

  Future<void> _save() async {
    if (_name.trim().isEmpty) return notifyError('রোলের নাম লিখুন');
    if (_keys.isEmpty) return notifyError('অন্তত একটি অনুমতি দিন');
    final id = idOf(widget.role);
    setState(() => _busy = true);
    try {
      final res = mapOf(await call(id.isEmpty ? 'POST' : 'PUT', '/api/v1/roles/$id', {'name': _name.trim(), 'description': _about.trim(), 'permissions': _keys}));
      notifySuccess(id.isEmpty ? 'নতুন রোল তৈরি হয়েছে' : 'রোল হালনাগাদ হয়েছে');
      if (mounted) widget.onDone(id.isEmpty ? idOf(res) : id);
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final edit = idOf(widget.role).isNotEmpty;
    return box(
      vs([
        T(edit ? 'রোল এডিট' : 'নতুন রোল', s: 17, w: 700),
        field('রোলের নাম', Input(value: _name, maxLength: 40, hint: 'যেমন: হিসাবরক্ষক', onChanged: (v) => _name = v)),
        field('সংক্ষিপ্ত বিবরণ', Input(value: _about, maxLength: 200, hint: 'এই রোল কী কাজের জন্য', onChanged: (v) => _about = v), opt: '(ঐচ্ছিক)'),
        T('এই রোলের অনুমতি: প্রতিটি বিভাগে দেখা, যোগ, এডিট, মোছা আলাদা করে দিন', s: 14, w: 600),
        PermissionPicker(areas: widget.areas, value: _keys, onChange: (v) => setState(() => _keys = v)),
        wr([
          Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : edit ? 'সংরক্ষণ করুন' : 'রোল তৈরি করুন', onTap: _save, busy: _busy),
          Btn.soft('বাতিল', onTap: () => widget.onDone(null)),
        ], gap: 8),
      ], gap: 18),
      bg: widget.compact ? C.brandA(.03) : C.surface,
      bd: widget.compact ? C.brandA(.35) : C.line,
      r: 16,
      p: pa(widget.compact ? 14 : 20),
      shadow: widget.compact ? null : shadowSm,
    );
  }
}

/// একজনের মূল রোল, বাড়তি রোল ও আলাদা অনুমতি
class AccessEditor extends StatefulWidget {
  const AccessEditor({super.key, required this.user, required this.onClose, required this.onSaved});

  final J user;
  final VoidCallback onClose, onSaved;

  @override
  State<AccessEditor> createState() => _AccessEditorState();
}

class _AccessEditorState extends State<AccessEditor> {
  late String _role = truthy(widget.user['role']) ? str(widget.user['role']) : 'user';
  late final _extra = {...keysOf(widget.user['extraRoles'])};
  late List<String> _keys = keysOf(widget.user['permissions']);
  List<J> _areas = const [], _roles = const [];
  Object? _error;
  J? _form;
  bool _ready = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (areas, roles) = await loadRoles();
      if (!mounted) return;
      setState(() {
        _areas = areas;
        _roles = roles;
        _ready = true;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<String> get _fromRoles => {for (final r in _roles) if (_extra.contains(idOf(r))) ...keysOf(r['permissions'])}.toList();

  Future<void> _save() async {
    final locked = _fromRoles;
    setState(() => _busy = true);
    try {
      await call('PATCH', '/api/auth/user/update/${idOf(widget.user)}', {
        'role': _role,
        // রোলের তালিকা না এলে আগের বাড়তি অনুমতিতে হাত দেওয়া হয় না
        if (_ready) 'extraRoles': [..._extra],
        if (_ready) 'permissions': [for (final k in _keys) if (!locked.contains(k)) k],
      });
      notifySuccess('অনুমতি সংরক্ষণ হয়েছে');
      if (mounted) widget.onSaved();
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _section(String title, String text, List<Widget> children) => vs([T(title, s: 17, w: 700), T(text, s: 13.5, c: C.muted), gapH(6), ...children], gap: 6);

  Widget _roleCard(J r) {
    final id = idOf(r), on = _extra.contains(id), lines = describePermissions(_areas, keysOf(r['permissions']));
    return box(
      vs([
        hs([
          ex(Check(
            value: on,
            size: 18,
            onChange: (v) => setState(() => v ? _extra.add(id) : _extra.remove(id)),
            child: vs([T(str(r['name']), s: 15, w: 700), T(truthy(r['description']) ? str(r['description']) : '${bn(keysOf(r['permissions']).length)}টি অনুমতি', s: 12, c: C.muted)]),
          )),
          Tap(onTap: () => setState(() => _form = r), child: Padding(padding: pd(8, 8), child: T('এডিট', s: 13, w: 600, c: C.brand))),
        ], gap: 8),
        if (lines.isNotEmpty) T([for (final (l, t) in lines) '$l: $t'].join(' | '), s: 11.5, lh: 18, c: C.muted),
      ], gap: 8),
      bg: on ? C.brandA(.07) : null,
      bd: on ? C.brand : C.line,
      r: 12,
      p: pa(12),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user, name = truthy(u['name']) ? str(u['name']) : 'নামহীন';
    final locked = _fromRoles, direct = [for (final k in _keys) if (!locked.contains(k)) k];
    return Sheet(
      onClose: widget.onClose,
      title: 'রোল ও অনুমতি',
      head: Padding(
        padding: po(l: 16, r: 16, b: 12),
        child: hs([
          avatar(name, size: 44, s: 16),
          ex(vs([
            T(name, s: 16, w: 700, max: 1),
            T(str(u['email']), s: 13, c: C.muted, max: 1),
            if (truthy(u['roleUpdatedBy'])) T('শেষ পরিবর্তন: ${u['roleUpdatedBy']} · ${dateBn(u['roleUpdatedAt'], Df.dmyt)}', s: 12, c: C.muted),
          ])),
        ], gap: 12),
      ),
      footer: hs([
        ex(_role == 'admin' ? T('সব অনুমতি', s: 13, c: C.muted) : TR([sp('মূল রোল '), b(roleLabels[_role] ?? _role), sp(' + বাড়তি '), b(bn({...locked, ...direct}.length)), sp('টি অনুমতি')], s: 13, c: C.muted)),
        Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : 'সংরক্ষণ করুন', onTap: _save, busy: _busy, p: pd(18, 11), s: 14),
      ], gap: 10),
      child: vs([
        _section('১. মূল রোল', 'ক্লাব সদস্য বা গ্রামবাসী দিলে সেই রোলের সব কিছু পাবে।', [
          for (final r in baseRoles)
            Tap(
              onTap: () => setState(() => _role = r),
              child: box(
                hs([
                  ex(vs([T(roleLabels[r]!, s: 14.5, w: 700, c: _role == r ? C.brand : null), T(_baseHint[r]!, s: 12, c: C.muted)])),
                  if (_role == r) Ic('check', size: 18, c: C.brand),
                ], gap: 10),
                bg: _role == r ? C.brandA(.07) : null,
                bd: _role == r ? C.brand : C.line,
                r: 12,
                p: pd(12, 10),
              ),
            ),
        ]),
        if (_role == 'admin')
          note('সুপার অ্যাডমিন সব কিছু করতে পারে, তাই আলাদা অনুমতির দরকার নেই।', bg: C.danger.withValues(alpha: .08), c: C.danger, s: 14, r: 12, p: pa(16))
        else if (_error != null)
          loadFailed(_error!, () => unawaited(_load()))
        else if (!_ready)
          const Loading(rows: 3)
        else ...[
          _section('২. বাড়তি রোল', 'একাধিক দেওয়া যায়। দরকারি রোল না থাকলে এখানেই নতুন তৈরি করুন, তৈরি হলে এই ব্যবহারকারীকে দেওয়া হয়ে যাবে।', [
            for (final r in _roles) _roleCard(r),
            if (_form case final form?)
              RoleForm(
                key: ValueKey(idOf(form)),
                compact: true,
                role: form,
                areas: _areas,
                onDone: (id) {
                  if (id != null && id.isNotEmpty && idOf(form).isEmpty) _extra.add(id);
                  setState(() => _form = null);
                  if (id != null) unawaited(_load());
                },
              )
            else
              Align(alignment: Alignment.centerLeft, child: Btn.soft('নতুন রোল তৈরি করুন', icon: 'plus', iconSize: 16, onTap: () => setState(() => _form = {}))),
          ]),
          _section('৩. আলাদা করে অনুমতি', 'শুধু এই ব্যবহারকারীর জন্য। রোল থেকে পাওয়াগুলো ঝাপসা টিক দেওয়া থাকে।', [
            PermissionPicker(areas: _areas, value: direct, locked: locked, onChange: (v) => setState(() => _keys = v)),
          ]),
        ],
      ], gap: 24),
    );
  }
}

class UsersTab extends StatefulWidget {
  const UsersTab({super.key});

  @override
  State<UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  final _paging = Paging(sort: 'created', filters: {'role': ''});
  final _list = GlobalKey<PagedViewState>();
  Map<String, String> _names = const {};
  J _counts = const {};
  String _busy = '';
  J? _editing;

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    try {
      final (_, roles) = await loadRoles();
      if (mounted) setState(() => _names = {for (final r in roles) idOf(r): str(r['name'])});
    } catch (_) {
      // নামের চিপ না দেখালেও তালিকা চলে
    }
  }

  Future<void> _work(J u, Future<void> Function() job, String done) async {
    setState(() => _busy = idOf(u));
    try {
      await job();
      notifySuccess(done);
      await _list.currentState?.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  num get _everyone => _counts.values.fold<num>(0, (t, n) => t + numOf(n));
  String _who(J u) => truthy(u['name']) ? str(u['name']) : str(u['email']);
  String _roleOf(J u) => truthy(u['role']) ? str(u['role']) : 'user';

  Future<void> _change(J u, String role) async {
    if (role == _roleOf(u)) return;
    final ok = await confirmAction(title: 'রোল পরিবর্তন করবেন?', text: '${_who(u)} → ${roleLabels[role]}', confirmText: 'হ্যাঁ, পরিবর্তন করুন', danger: role == 'admin');
    if (ok) await _work(u, () => call('PATCH', '/api/auth/user/update/${idOf(u)}', {'role': role}), 'রোল পরিবর্তন হয়েছে');
  }

  Future<void> _remove(J u) async {
    final ok = await confirmAction(title: 'ব্যবহারকারী মুছবেন?', text: '${_who(u)} স্থায়ীভাবে মুছে যাবে।', confirmText: 'হ্যাঁ, মুছুন', danger: true);
    if (ok) await _work(u, () => call('DELETE', '/api/auth/user/delete/${idOf(u)}'), 'ব্যবহারকারী মুছে ফেলা হয়েছে');
  }

  Widget _row(J u) {
    final role = _roleOf(u), extra = [for (final id in keysOf(u['extraRoles'])) if (_names[id] != null) _names[id]!], more = keysOf(u['permissions']).length, busy = _busy == idOf(u);
    return Opacity(
      opacity: busy ? .5 : 1,
      child: IgnorePointer(
        ignoring: busy,
        child: Padding(
          padding: po(l: 12, r: 6, t: 10, b: 8),
          child: vs([
            hs([
              avatar(_who(u), size: 38),
              ex(vs([T(truthy(u['name']) ? str(u['name']) : 'নামহীন', s: 15, w: 600, max: 1), T(str(u['email']), s: 12, c: C.muted, max: 1)])),
              chip(roleLabels[role] ?? role, _roleTone[role] ?? 'muted'),
              const SizedBox(width: 2),
            ], gap: 10),
            if (role != 'admin' && (extra.isNotEmpty || more > 0)) wr([for (final n in extra) chip(n), if (more > 0) chip('+${bn(more)}টি আলাদা অনুমতি', 'muted')], gap: 4),
            hs([
              SizedBox(
                width: 148,
                child: Pick(value: role, onChange: (v) => _change(u, v), p: pd(12, 8), style: ts(13, lh: 20), minMenu: 170, options: [for (final r in baseRoles) Opt(roleLabels[r]!, value: r)]),
              ),
              Btn.soft('অনুমতি', icon: 'shield', iconSize: 15, p: pd(12, 9), s: 13, onTap: () => setState(() => _editing = u)),
              const Spacer(),
              IconBtn(onTap: () => _remove(u), icon: 'trash', iconSize: 17, size: 42, c: C.danger, label: '${_who(u)} মুছুন'),
            ], gap: 8),
          ], gap: 8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      PagedView(
        key: _list,
        paging: _paging,
        load: (p) async {
          final data = await call('GET', '/api/auth/user?${p.query}');
          _counts = mapOf(pageOf(data)['counts']);
          return data;
        },
        hint: 'নাম, ই-মেইল বা ফোন দিয়ে খুঁজুন',
        unit: ' জন',
        empty: 'কাউকে পাওয়া যায়নি',
        sorts: const [('created', 'যোগদান', 'পুরনো আগে', 'নতুন আগে'), ('name', 'নাম', 'অ থেকে হ / A-Z', 'হ থেকে অ / Z-A'), ('email', 'ই-মেইল', 'A-Z', 'Z-A')],
        filters: (p, set) => hScroll([
          for (final r in ['', ...baseRoles])
            Tap(
              onTap: () => set(() => p.filters['role'] = r),
              child: () {
                final on = p.f('role') == r;
                return box(
                  hs([T(r.isEmpty ? 'সবাই' : roleLabels[r]!, s: 13.5, w: 600, c: on ? Colors.white : C.ink), T(bn(r.isEmpty ? _everyone : numOf(_counts[r])), s: 12, w: 600, c: on ? Colors.white70 : C.muted)], gap: 6, min: true),
                  bg: on ? C.solid : C.ink.withValues(alpha: .05),
                  r: 10,
                  p: pd(12, 9),
                );
              }(),
            ),
        ]),
        exports: (p) => [
          PadButton(
            title: 'ব্যবহারকারীর তালিকা',
            note: p.f('role').isEmpty ? '' : roleLabels[p.f('role')]!,
            from: p.from,
            to: p.to,
            load: (a, b) async {
              final list = await fetchAll('/api/auth/user', {'q': p.q, 'role': p.f('role'), 'from': a, 'to': b, 'sort': 'name', 'order': 'asc'});
              return PadData(
                cols: const [PadCol('#'), PadCol('নাম'), PadCol('ই-মেইল'), PadCol('ফোন'), PadCol('রোল')],
                rows: [for (final (i, u) in list.indexed) [bn(i + 1), str(u['name']), str(u['email']), str(u['phone']), roleLabels[_roleOf(u)] ?? _roleOf(u)]],
              );
            },
          ),
        ],
        head: (_, ready) => [Head('ম্যানেজ ইউজার', sub: ready ? 'মোট ${bn(_everyone)} জন ব্যবহারকারী' : 'ব্যবহারকারী, রোল ও অনুমতি')],
        rows: (items, _, __) => rowsCard([for (final u in items) _row(u)]),
      ),
      if (_editing != null)
        AccessEditor(
          key: ValueKey(idOf(_editing!)),
          user: _editing!,
          onClose: () => setState(() => _editing = null),
          onSaved: () {
            setState(() => _editing = null);
            unawaited(_loadNames());
            unawaited(_list.currentState?.reload());
          },
        ),
    ]);
  }
}

class RolesTab extends StatefulWidget {
  const RolesTab({super.key});

  @override
  State<RolesTab> createState() => _RolesTabState();
}

class _RolesTabState extends State<RolesTab> {
  final _scroll = ScrollController();
  List<J> _areas = const [], _roles = const [];
  Object? _error;
  bool _ready = false;
  J? _form;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final (areas, roles) = await loadRoles();
      if (!mounted) return;
      setState(() {
        _areas = areas;
        _roles = roles;
        _ready = true;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _edit(J role) {
    setState(() => _form = role);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  Future<void> _remove(J r) async {
    final n = numOf(r['users']);
    final ok = await confirmAction(title: '"${r['name']}" রোল মুছবেন?', text: n > 0 ? '${bn(n)} জন ব্যবহারকারী এই রোল থেকে পাওয়া অনুমতি হারাবেন।' : 'এই রোল কারো কাছে নেই।', confirmText: 'হ্যাঁ, মুছুন', danger: true);
    if (!ok) return;
    try {
      await call('DELETE', '/api/v1/roles/${idOf(r)}');
      notifySuccess('রোল মুছে ফেলা হয়েছে');
      await _load();
    } catch (e) {
      notifyError(e);
    }
  }

  Widget _card(J r) {
    final keys = keysOf(r['permissions']), by = r['createdBy'] == 'system' ? 'সিস্টেম (ডিফল্ট)' : str(r['createdBy']);
    return box(
      vs([
        hs([
          iconBox('shield', size: 44, icon_: 20, r: 12, bg: C.brandA(.1), c: C.brand),
          ex(vs([
            T(str(r['name']), s: 17, w: 700),
            if (truthy(r['description'])) T(str(r['description']), s: 13.5, c: C.muted),
            T('${bn(numOf(r['users']))} জন ব্যবহারকারী · ${bn(keys.length)}টি অনুমতি', s: 12, c: C.muted),
          ], gap: 2)),
          IconBtn(onTap: () => _edit(r), icon: 'edit', iconSize: 16, size: 38, label: '${r['name']} এডিট'),
          IconBtn(onTap: () => _remove(r), icon: 'trash', iconSize: 16, size: 38, c: C.danger, label: '${r['name']} মুছুন'),
        ], gap: 10),
        box(
          divided([
            for (final (label, text) in describePermissions(_areas, keys))
              Padding(padding: pd(12, 7), child: hs([ex(T(label, s: 13.5, w: 500)), chip(text, text == 'সব' ? 'brand' : 'muted')], gap: 10)),
          ]),
          bd: C.line,
          r: 12,
          clip: true,
        ),
        T('তৈরি: ${joinParts([by, dateBn(r['createdAt'], Df.dmyt)])}${truthy(r['updatedBy']) ? '\nশেষ এডিট: ${joinParts([r['updatedBy'], dateBn(r['updatedAt'], Df.dmyt)])}' : ''}', s: 12, c: C.muted),
      ], gap: 14),
      bg: C.surface,
      bd: C.line,
      r: 16,
      p: pa(16),
      shadow: shadowSm,
    );
  }

  @override
  Widget build(BuildContext context) => DashBody(scroll: _scroll, onRefresh: _load, children: [
        Head(
          'রোল ও অনুমতি',
          sub: 'নিজের মতো রোল তৈরি করুন (যেমন ম্যানেজার, হিসাবরক্ষক) এবং ঠিক করে দিন সে কী কী করতে পারবে। ব্যবহারকারীকে রোল দিন “ব্যবহারকারী” ট্যাব থেকে।',
          actions: [if (_form == null && _ready) Btn('নতুন রোল', icon: 'plus', iconSize: 16, onTap: () => _edit({}))],
        ),
        if (_form case final form?) ...[
          RoleForm(
            key: ValueKey(idOf(form)),
            role: form,
            areas: _areas,
            onDone: (id) {
              setState(() => _form = null);
              if (id != null) unawaited(_load());
            },
          ),
          gapH(16),
        ],
        box(
          TR([
            b('কীভাবে কাজ করে: '),
            sp('প্রত্যেকের একটি মূল রোল থাকে (ক্লাব সদস্য, গ্রামবাসী ইত্যাদি)। তার সাথে এখানের এক বা একাধিক রোল যোগ করলে সে বাড়তি শুধু সেই অনুমতিগুলো পায়। যেমন ক্লাব সদস্য + ম্যানেজার = ক্লাবের সব কিছু + আয়-ব্যয় ও মাসিক চাঁদার হিসাব। ব্যবহারকারী, রোল ও কার্যক্রমের ইতিহাস শুধু সুপার অ্যাডমিনের, এগুলো কাউকে দেওয়া যায় না।'),
          ], s: 14, lh: 22),
          bg: C.brandA(.05),
          bd: C.brandA(.25),
          r: 16,
          p: pa(16),
          mg: po(b: 16),
        ),
        if (_error != null && !_ready)
          loadFailed(_error!, () => unawaited(_load()))
        else if (!_ready)
          const Loading(rows: 4)
        else if (_roles.isEmpty)
          const Nothing('এখনো কোনো রোল নেই')
        else
          vs([for (final r in _roles) _card(r)], gap: 16),
      ]);
}
