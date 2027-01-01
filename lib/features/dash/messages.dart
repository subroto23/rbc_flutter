import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';

/*
 * ই-মেইল ও নোটিফিকেশন: একজনকে, সবাইকে, পুশ ও অটোমেটিক। পাঠানোর কাজ সার্ভার করে।
 */

class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});

  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  static const _kinds = [('personal', 'ব্যক্তিগত ই-মেইল', 'mail'), ('all', 'সবার জন্য ই-মেইল', 'users'), ('push', 'পুশ নোটিফিকেশন', 'phone'), ('auto', 'অটোমেটিক', 'history')];

  String _tab = 'personal', _to = '', _email = '', _subject = '', _text = '', _title = '', _body = '', _image = '', _busy = '';
  List<J> _users = const [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    try {
      final list = await fetchAll('/api/auth/user', {'sort': 'name', 'order': 'asc'});
      if (mounted) setState(() => _users = [for (final u in list) if (truthy(u['email'])) u]);
    } catch (_) {
      // তালিকা দেখার অনুমতি না থাকলে ই-মেইল হাতে লেখা যায়
    }
  }

  Future<void> _send(String key, String path, J body, String done, [VoidCallback? clear]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = key);
    try {
      final res = await call('POST', path, body);
      // ই-মেইল না গেলেও সার্ভার ২০০ দেয়, কারণটা success-এ থাকে
      if (res is Map && res['success'] == false) throw 'পাঠানো যায়নি, কিছুক্ষণ পর আবার চেষ্টা করুন';
      notifySuccess(done);
      if (mounted) setState(() => clear?.call());
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  void _clearMail() => _subject = _text = '';

  Future<void> _personal() async {
    if (_email.trim().isEmpty || _subject.trim().isEmpty || emptyHtml(_text)) return notifyError('প্রাপক, বিষয় ও বার্তা লিখুন');
    await _send('personal', '/api/v1/sms/events', {'email': _email.trim(), 'subject': _subject.trim(), 'text': _text}, 'ই-মেইল পাঠানো হয়েছে', _clearMail);
  }

  Future<void> _all() async {
    if (_subject.trim().isEmpty || emptyHtml(_text)) return notifyError('বিষয় ও বার্তা লিখুন');
    if (!await confirmAction(title: 'সবাইকে ই-মেইল পাঠাবেন?', text: 'সব সদস্যের কাছে এই ই-মেইল যাবে।', confirmText: 'হ্যাঁ, পাঠান', danger: false)) return;
    await _send('all', '/api/v1/sms/month-cada/due', {'subject': _subject.trim(), 'text': _text}, 'সবাইকে ই-মেইল পাঠানো হয়েছে', _clearMail);
  }

  Future<void> _push() async {
    if (_title.trim().isEmpty) return notifyError('শিরোনাম লিখুন');
    if (!await confirmAction(title: 'সবাইকে নোটিফিকেশন পাঠাবেন?', text: _title.trim(), confirmText: 'হ্যাঁ, পাঠান', danger: false)) return;
    await _send('push', '/api/v1/push/broadcast', {'title': _title.trim(), 'body': _body.trim(), if (_image.trim().isNotEmpty) 'image': _image.trim()}, 'নোটিফিকেশন পাঠানো হয়েছে', () => _title = _body = _image = '');
  }

  Future<void> _auto(String key, String path, String title) async {
    if (!await confirmAction(title: title, text: 'সংশ্লিষ্ট সবার কাছে ই-মেইল যাবে।', confirmText: 'হ্যাঁ, পাঠান', danger: false)) return;
    await _send(key, path, {}, 'ই-মেইল পাঠানো হয়েছে');
  }

  Widget _sendBtn(String key, String text, VoidCallback onTap) => Btn(_busy == key ? 'পাঠানো হচ্ছে…' : text, onTap: _busy.isEmpty ? onTap : null, busy: _busy == key, full: true, p: pd(24, 12));

  List<Widget> _mail() => [
        field('বিষয়', Input(value: _subject, hint: 'ই-মেইলের বিষয়', onChanged: (v) => _subject = v)),
        field('বার্তা', HtmlInput(value: _text, title: 'ই-মেইল', hint: 'ই-মেইল লিখুন', onChanged: (v) => setState(() => _text = v))),
      ];

  Widget _autoCard(String key, String icon, String title, String text, String path, String ask) => box(
        vs([
          Align(alignment: Alignment.centerLeft, child: iconBox(icon, size: 44, icon_: 20, r: 12, bg: C.brandA(.1), c: C.brand)),
          T(title, w: 700),
          T(text, s: 14, c: C.muted),
          Btn.soft(_busy == key ? 'পাঠানো হচ্ছে…' : 'এখনই পাঠান', onTap: _busy.isEmpty ? () => _auto(key, path, ask) : null, busy: _busy == key, full: true),
        ], gap: 12),
        bd: C.line,
        r: 16,
        p: pa(18),
      );

  List<Widget> _form() => switch (_tab) {
        'personal' => [
            field(
              'প্রাপক',
              _users.isEmpty
                  ? Input(value: _email, hint: 'ই-মেইল ঠিকানা', onChanged: (v) => _email = v)
                  : Combo(
                      value: _to,
                      hint: 'নাম বা ই-মেইল খুঁজুন',
                      onChange: (v, o) => setState(() {
                        _to = v;
                        _email = o?.value ?? v;
                      }),
                      options: [for (final u in _users) Opt(truthy(u['name']) ? '${u['name']} — ${u['email']}' : str(u['email']), value: str(u['email']))],
                    ),
            ),
            ..._mail(),
            _sendBtn('personal', 'ই-মেইল পাঠান', _personal),
          ],
        'all' => [..._mail(), _sendBtn('all', 'সবাইকে পাঠান', _all)],
        'push' => [
            field('শিরোনাম', Input(value: _title, hint: 'নোটিফিকেশনের শিরোনাম', onChanged: (v) => _title = v)),
            field('বিস্তারিত', Input(value: _body, lines: 3, hint: 'সংক্ষিপ্ত বার্তা', onChanged: (v) => _body = v)),
            field('ছবির লিংক', Input(value: _image, hint: 'https://…', onChanged: (v) => _image = v), opt: '(ঐচ্ছিক)'),
            _sendBtn('push', 'নোটিফিকেশন পাঠান', _push),
          ],
        _ => [
            _autoCard('ev', 'calendar', 'উৎসবের ই-মেইল', 'আসন্ন উৎসবের তথ্য সবাইকে স্বয়ংক্রিয়ভাবে পাঠানো হবে।', '/api/v1/sms/events/auto', 'উৎসবের ই-মেইল পাঠাবেন?'),
            _autoCard('due', 'wallet', 'বকেয়ার ই-মেইল', 'যাদের মাসিক চাঁদা বকেয়া আছে, তাদের মনে করিয়ে দেওয়া হবে।', '/api/v1/sms/month-cada/auto', 'বকেয়ার ই-মেইল পাঠাবেন?'),
          ],
      };

  @override
  Widget build(BuildContext context) => DashBody(children: [
        const Head('ই-মেইল ও নোটিফিকেশন', sub: 'সদস্যদের সাথে যোগাযোগ এক জায়গা থেকে'),
        box(
          grid([
            for (final (k, label, icon) in _kinds)
              Tap(
                onTap: () => setState(() => _tab = k),
                child: box(hs([Ic(icon, size: 16, c: _tab == k ? C.brand : C.muted), fx(T(label, s: 13, w: 600, c: _tab == k ? C.ink : C.muted, max: 1))], gap: 6, m: MainAxisAlignment.center), bg: _tab == k ? C.surface : null, r: 12, p: pd(4, 11), shadow: _tab == k ? shadowSm : null),
              ),
          ], gap: 4),
          bg: C.ink.withValues(alpha: .06),
          r: 16,
          p: pa(4),
          mg: po(b: 16),
        ),
        KeyedSubtree(key: ValueKey(_tab), child: formCard(_form())),
      ]);
}
