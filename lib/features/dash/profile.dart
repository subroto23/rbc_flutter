import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/dash/dues.dart' show dueMonthsOf;
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

/*
 * প্রোফাইল: নাম ও ছবি, ইউজারনেম, মাসিক চাঁদার অবস্থা।
 */

class DashProfile extends StatefulWidget {
  const DashProfile({super.key, required this.me});

  final Me me;

  @override
  State<DashProfile> createState() => _DashProfileState();
}

class _DashProfileState extends State<DashProfile> {
  late String _name = context.read<AuthController>().user?.name ?? widget.me.name;
  String _photo = '', _user = '', _hint = '';
  bool _busy = false, _uploading = false, _checking = false, _ok = false, _savingUser = false;
  int? _due;
  Timer? _typing;

  String get _current => str(widget.me.data['username']);

  @override
  void initState() {
    super.initState();
    _user = _current;
    if (widget.me.role == 'rbc') _loadDue();
  }

  @override
  void dispose() {
    _typing?.cancel();
    super.dispose();
  }

  Future<void> _loadDue() async {
    try {
      final d = mapOf(await call('GET', '/api/month/cada/'));
      if (mounted) setState(() => _due = dueMonthsOf(d));
    } catch (_) {
      // বকেয়া না এলে শুধু চাঁদার পাতার লিংক থাকে
    }
  }

  Future<void> _pick() async {
    try {
      setState(() => _uploading = true);
      final url = await pickAndUpload(max: 800);
      if (url != null) _photo = url;
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (_name.trim().isEmpty) return notifyError('নাম লিখুন');
    setState(() => _busy = true);
    try {
      await context.read<AuthController>().updateProfile(_name.trim(), photo: _photo.isEmpty ? null : _photo);
      await MeStore.load();
      _photo = '';
      notifySuccess('প্রোফাইল আপডেট হয়েছে');
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _clean(String v) => v.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();

  void _type(String v) {
    _typing?.cancel();
    final u = _clean(v);
    setState(() {
      _user = v;
      _ok = false;
      _hint = '';
      _checking = u.isNotEmpty && u != _current;
    });
    if (!_checking) return;
    _typing = Timer(const Duration(milliseconds: 400), () async {
      J r = const {};
      try {
        r = mapOf(mapOf(await call('GET', '/api/auth/username/check?${queryOf({'u': u})}'))['payload']);
      } catch (_) {
        r = const {'message': 'যাচাই করা যায়নি, ইন্টারনেট দেখে আবার লিখুন'};
      }
      if (!mounted || _clean(_user) != u) return;
      setState(() {
        _checking = false;
        _ok = r['valid'] == true && r['available'] == true;
        _hint = str(r['message']);
      });
    });
  }

  Future<void> _saveUser() async {
    setState(() => _savingUser = true);
    try {
      await call('PATCH', '/api/auth/username', {'username': _clean(_user)});
      await MeStore.load();
      notifySuccess('ইউজারনেম সংরক্ষিত');
      if (mounted) setState(() => _ok = false);
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _savingUser = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user, me = widget.me, photo = _photo.isNotEmpty ? _photo : user?.photo ?? '', name = user?.name ?? me.name, due = _due ?? 0;
    return DashBody(onRefresh: () async => MeStore.load(), children: [
      panel(
        vs([
          Center(
            child: Container(
              padding: pa(4),
              decoration: BoxDecoration(shape: BoxShape.circle, color: C.brandA(.15)),
              child: photo.isEmpty ? avatar(name, size: 108, s: 40) : TapPhoto(bigPhoto(photo), child: ClipOval(child: SizedBox(width: 108, height: 108, child: FitImage(photo)))),
            ),
          ),
          gapH(4),
          T(name.isEmpty ? 'সদস্য' : name, s: 20, w: 700, align: TextAlign.center),
          if (_current.isNotEmpty) T('@$_current', s: 14, w: 600, c: C.brand, align: TextAlign.center),
          T(me.email, s: 14, c: C.muted, align: TextAlign.center),
          Center(child: wr([chip(roleLabels[me.role] ?? me.role, 'accent'), for (final r in me.customRoles) chip(r)], gap: 6)),
          if (me.role == 'rbc')
            Padding(
              padding: po(t: 10),
              child: Tap(
                onTap: () => openLink(context, '/dashboard/dues-center?tab=my'),
                child: box(
                  hs([
                    ex(vs([
                      T('মাসিক চাঁদা', s: 12, c: C.muted),
                      T(_due == null ? 'হিসাব দেখুন' : due > 0 ? '${bn(due)} মাস বকেয়া · ${taka(due * 50)}' : 'কোনো বকেয়া নেই', s: 15, w: 700, c: _due == null ? null : due > 0 ? C.danger : C.success),
                    ])),
                    Ic('arrowRight', size: 16, c: C.muted),
                  ]),
                  bd: C.line,
                  r: 16,
                  p: pa(14),
                ),
              ),
            ),
        ], gap: 6),
        p: pa(22),
      ),
      gapH(20),
      formCard([
        T('তথ্য পরিবর্তন', s: 17, w: 700),
        field('নাম', Input(value: _name, onChanged: (v) => _name = v)),
        field('ই-মেইল', box(T(me.email, s: 15, c: C.muted), bg: C.surface2, bd: C.line, r: 12, p: pd(16, 13))),
        field('প্রোফাইল ছবি', Btn.soft(_uploading ? 'ছবি তোলা হচ্ছে…' : _photo.isNotEmpty ? 'নতুন ছবি বাছাই হয়েছে' : 'নতুন ছবি নির্বাচন করুন', icon: 'upload', iconSize: 16, busy: _uploading, full: true, onTap: _pick)),
        saveBtn('সংরক্ষণ করুন', _uploading ? null : _save, busy: _busy),
      ]),
      gapH(20),
      formCard([
        vs([T('ইউজারনেম', s: 17, w: 700), T('তহবিলের টিমে (ম্যানেজার/সহকারী) আপনাকে যোগ করতে এই নামটিই লাগে, ই-মেইল নয়।', s: 14, c: C.muted)], gap: 4),
        Input(value: _user, hint: 'যেমন: suman.das', maxLength: 21, onChanged: _type, lead: Padding(padding: po(l: 14), child: T('@', s: 15, c: C.muted))),
        if (_checking || _hint.isNotEmpty) T(_checking ? 'দেখা হচ্ছে…' : _hint, s: 14, c: _checking ? C.muted : _ok ? C.success : C.danger) else if (_current.isNotEmpty) T('এখনকার ইউজারনেম: @$_current', s: 14, c: C.muted),
        T('৩–২০ অক্ষর: ইংরেজি ছোট অক্ষর (a-z), সংখ্যা, ডট (.) ও আন্ডারস্কোর (_)।', s: 12, c: C.muted),
        saveBtn('ইউজারনেম সংরক্ষণ', _ok ? _saveUser : null, busy: _savingUser),
      ], gap: 14),
    ]);
  }
}
