import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/posts/post_api.dart';
import 'package:rbc_flutter_professional/features/present/present_page.dart';

/*
 * সাইট সেটিংস: ব্যানার, গুগল মিট, প্রেজেন্টেশন।
 */

class _BannerKind {
  const _BannerKind(this.label, this.hint, this.ratio, this.list, this.add, this.del);

  final String label, hint, list, add, del;
  final double ratio;
}

const _bannerKinds = {
  'web': _BannerKind('ওয়েবসাইট হিরো', 'প্রস্তাবিত মাপ ১৯২০ × ৮২০ (২১:৯)। পুরো ছবিই দেখানো হবে, কাটবে না।', 21 / 9, '/api/v1/banners', '/api/v1/create-banner', '/api/v1/banners/delete'),
  'top': _BannerKind('অ্যাপ টপ', 'প্রস্তাবিত মাপ ১২৮০ × ৬৪০ (২:১)। অ্যাপের হোমের উপরে দেখায়।', 2, '/api/v1/top-banners', '/api/v1/top-banners', '/api/v1/top-banners'),
  'bottom': _BannerKind('অ্যাপ বটম', 'প্রস্তাবিত মাপ ১২৮০ × ৬৪০ (২:১)। অ্যাপের হোমের নিচে দেখায়।', 2, '/api/v1/bottom-banners', '/api/v1/bottom-banners', '/api/v1/bottom-banners'),
};

class BannersTab extends StatefulWidget {
  const BannersTab({super.key});

  @override
  State<BannersTab> createState() => _BannersTabState();
}

class _BannersTabState extends State<BannersTab> {
  String _kind = 'web', _mode = 'upload', _title = '', _link = '', _busy = '';
  XFile? _file;
  List<J>? _items;
  Object? _error;
  int _run = 0;

  _BannerKind get kind => _bannerKinds[_kind]!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final run = ++_run;
    try {
      final res = await call('GET', kind.list), m = mapOf(res);
      if (mounted && run == _run) {
        setState(() {
          _items = maps(res is List ? res : m['payload'] is List ? m['payload'] : m['data']);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && run == _run) setState(() => _error = e);
    }
  }

  void _tab(String k) {
    setState(() {
      _kind = k;
      _items = null;
      _error = null;
    });
    unawaited(_load());
  }

  Future<void> _pick() async {
    try {
      final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88, maxWidth: 1920, maxHeight: 1920);
      if (f != null && mounted) setState(() => _file = f);
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _save() async {
    final link = _link.trim();
    if (_mode == 'upload' && _file == null) return notifyError('একটি ছবি নির্বাচন করুন');
    if (_mode == 'link' && !RegExp(r'^https?://', caseSensitive: false).hasMatch(link)) return notifyError('সঠিক ছবির লিংক দিন (https:// দিয়ে শুরু)');
    final k = kind;
    try {
      setState(() => _busy = _mode == 'upload' ? 'আপলোড হচ্ছে…' : 'সংরক্ষণ হচ্ছে…');
      final url = _mode == 'upload' ? await PostApi(ApiClient.instance).uploadImage(_file!.path) : link;
      if (mounted) setState(() => _busy = 'সংরক্ষণ হচ্ছে…');
      await call('POST', k.add, {'title': _title.trim().isEmpty ? k.label : _title.trim(), 'url': url});
      notifySuccess('ব্যানার যুক্ত হয়েছে');
      _title = _link = '';
      _file = null;
      await _load();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  Future<void> _remove(J b) async {
    if (!await confirmAction(title: 'ব্যানারটি মুছবেন?', text: truthy(b['title']) ? str(b['title']) : 'ব্যানারটি আর কোথাও দেখাবে না।', confirmText: 'হ্যাঁ, মুছুন', danger: true)) return;
    try {
      await call('DELETE', '${kind.del}/${idOf(b)}');
      notifySuccess('ব্যানার মুছে ফেলা হয়েছে');
      await _load();
    } catch (e) {
      notifyError(e);
    }
  }

  Widget _frame(Widget child) => ClipRRect(borderRadius: BorderRadius.circular(12), child: AspectRatio(aspectRatio: kind.ratio, child: ColoredBox(color: C.ink.withValues(alpha: .06), child: child)));

  @override
  Widget build(BuildContext context) {
    final list = _items ?? const <J>[];
    return DashBody(onRefresh: _load, children: [
      const Head('ব্যানার ব্যবস্থাপনা', sub: 'ওয়েবসাইট ও মোবাইল অ্যাপের ব্যানার এক জায়গা থেকে যুক্ত বা মুছুন'),
      segmented({for (final k in _bannerKinds.entries) k.key: k.value.label}, _kind, _tab),
      gapH(16),
      formCard([
        T('নতুন ব্যানার', s: 17, w: 700),
        field('শিরোনাম', Input(value: _title, hint: 'যেমন: দুর্গাপূজা ২০২৬', onChanged: (v) => _title = v), opt: '(ঐচ্ছিক)'),
        segmented(const {'upload': 'ফোন থেকে আপলোড', 'link': 'লিংক দিন'}, _mode, (v) => setState(() => _mode = v)),
        if (_mode == 'upload')
          Tap(
            onTap: _pick,
            label: 'ছবি বাছাই করুন',
            child: _file != null
                ? _frame(Image.file(File(_file!.path), fit: BoxFit.contain))
                : Dashed(r: 16, w: 2, child: Padding(padding: pa(24), child: vs([Center(child: Ic('upload', size: 26, c: C.muted)), T('চাপ দিয়ে ছবি বাছাই করুন', s: 14, c: C.muted, align: TextAlign.center)], gap: 8))),
          )
        else ...[
          field('ছবির লিংক', Input(value: _link, hint: 'https://…', onChanged: (v) => setState(() => _link = v))),
          if (_link.trim().startsWith('http')) _frame(FitImage(_link)),
        ],
        T(kind.hint, s: 12, c: C.muted),
        Btn(_busy.isEmpty ? 'ব্যানার যুক্ত করুন' : _busy, onTap: _save, busy: _busy.isNotEmpty, full: true, p: pd(24, 12)),
      ], gap: 16),
      gapH(24),
      hs([ex(T('বর্তমান ব্যানার', s: 17, w: 700)), chip('${bn(list.length)} টি', 'muted')]),
      gapH(12),
      if (_error != null)
        loadFailed(_error!, () => unawaited(_load()))
      else if (_items == null)
        const Loading(rows: 3)
      else if (list.isEmpty)
        const Nothing('এখনো কোনো ব্যানার নেই')
      else
        vs([
          for (final x in list)
            box(
              vs([
                TapPhoto(x['url'], child: _frame(FitImage(x['url']))),
                Padding(
                  padding: po(l: 14, r: 6, t: 4, b: 4),
                  child: hs([ex(T(truthy(x['title']) ? str(x['title']) : 'শিরোনামহীন', s: 14, w: 600, max: 1)), IconBtn(onTap: () => _remove(x), icon: 'trash', iconSize: 16, size: 42, c: C.danger, label: 'ব্যানার মুছুন')]),
                ),
              ]),
              bg: C.surface,
              bd: C.line,
              r: 16,
              clip: true,
              shadow: shadowSm,
            ),
        ], gap: 14),
    ]);
  }
}

class MeetTab extends StatefulWidget {
  const MeetTab({super.key});

  @override
  State<MeetTab> createState() => _MeetTabState();
}

class _MeetTabState extends State<MeetTab> {
  final _v = {'title': '', 'meetLink': '', 'password': '', 'meetingDate': '', 'meetingTime': ''};
  J _now = const {};
  bool _busy = false;
  int _round = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = mapOf(mapOf(await call('GET', '/api/v1/google-meet'))['data']);
      if (mounted) setState(() => _now = d);
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _save() async {
    final link = _v['meetLink']!.trim();
    if (['title', 'meetLink', 'meetingDate', 'meetingTime'].any((k) => _v[k]!.trim().isEmpty)) return notifyError('টাইটেল, লিংক, তারিখ ও সময় দিন');
    if (!link.startsWith('https://')) return notifyError('লিংক https:// দিয়ে শুরু হতে হবে');
    setState(() => _busy = true);
    try {
      await call('POST', '/api/v1/google-meet', {for (final e in _v.entries) e.key: e.value.trim()});
      notifySuccess('মিটিং সংযোজন করা হয়েছে');
      _v.updateAll((_, __) => '');
      _round++;
      await _load();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _clock(String t) {
    final m = RegExp(r'^(\d\d):(\d\d)').firstMatch(t);
    if (m == null) return t;
    final h = int.parse(m[1]!);
    return '${h % 12 == 0 ? 12 : h % 12}:${m[2]} ${h < 12 ? 'AM' : 'PM'}';
  }

  String _p(String k) => _v[k]!.trim().isNotEmpty ? _v[k]!.trim() : str(_now[k]);

  Widget _line(String icon, String label, String value, {Widget? end}) => hs([
        iconBox(icon, size: 42, icon_: 18, r: 12, bg: C.brandA(.1), c: C.brand),
        ex(vs([T(label, s: 12, c: C.muted), T(value.isEmpty ? '—' : value, s: 15, w: 600)])),
        if (end != null) end,
      ], gap: 12);

  @override
  Widget build(BuildContext context) {
    final link = _p('meetLink'), day = _p('meetingDate');
    return DashBody(onRefresh: _load, children: [
      const Head('গুগল মিট', sub: 'নতুন অনলাইন মিটিং যুক্ত করুন; সদস্যরা অ্যাপ ও ওয়েবসাইটে লিংকটি দেখবেন।'),
      KeyedSubtree(
        key: ValueKey(_round),
        child: formCard([
          field('মিটিং টাইটেল', Input(value: _v['title']!, hint: 'মিটিংয়ের টাইটেল লিখুন', onChanged: (v) => setState(() => _v['title'] = v))),
          field('গুগল মিট লিংক', Input(value: _v['meetLink']!, hint: 'https://meet.google.com/…', onChanged: (v) => setState(() => _v['meetLink'] = v))),
          field('পাসওয়ার্ড', Input(value: _v['password']!, hint: 'থাকলে লিখুন', onChanged: (v) => setState(() => _v['password'] = v)), opt: '(ঐচ্ছিক)'),
          field('মিটিং তারিখ', DateInput(value: _v['meetingDate']!, onChanged: (v) => setState(() => _v['meetingDate'] = v))),
          field('মিটিং সময়', _clockInput()),
          saveBtn('মিটিং সংযোজন করুন', _save, busy: _busy),
        ], gap: 18),
      ),
      gapH(20),
      box(
        vs([
          box(vs([T('মিটিং প্রিভিউ', s: 12, w: 600, c: Colors.white70), T(_p('title').isEmpty ? 'মিটিং টাইটেল' : _p('title'), s: 18, lh: 27, w: 700, c: Colors.white)], gap: 2), bg: C.solid, p: pa(18)),
          Padding(
            padding: pa(18),
            child: vs([
              _line('link', 'মিটিং লিংক', link,
                  end: link.isEmpty
                      ? null
                      : Btn.soft('কপি', p: pd(14, 9), s: 13, onTap: () {
                          Clipboard.setData(ClipboardData(text: link));
                          notifySuccess('মিটিং লিংক কপি হয়েছে');
                        })),
              _line('calendar', 'মিটিং তারিখ', dateBn(day, Df.wdmy)),
              _line('clock', 'মিটিং সময়', _p('meetingTime')),
              if (_p('password').isNotEmpty) _line('lock', 'পাসওয়ার্ড', _p('password')),
              if (link.startsWith('https://')) Btn('মিটিংয়ে যোগ দিন', icon: 'video', full: true, onTap: () => openOutside(link)),
            ], gap: 16),
          ),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 16,
        clip: true,
        shadow: shadowSm,
      ),
    ]);
  }

  Widget _clockInput() => TimeInput(value: _raw, onChanged: (v) => setState(() {
        _raw = v;
        _v['meetingTime'] = _clock(v);
      }));
  String _raw = '';
}

const presentSections = [
  ('summary', 'এক নজরে হিসাব', 'মোট আয়, ব্যয়, উদ্বৃত্ত ও ব্যাংকে জমা'),
  ('income', 'আয়ের উৎস', 'কোন খাত থেকে কত আয়'),
  ('expense', 'ব্যয়ের খাত', 'কোথায় কত খরচ'),
  ('monthly', 'মাসভিত্তিক', 'প্রতি মাসের আয় ও ব্যয়'),
  ('category', 'ক্লাব ও গ্রাম আলাদা', 'দুই হিসাব পাশাপাশি'),
  ('compare', 'বছরে বছরে তুলনা', '২-৩ বছরের আয়-ব্যয় ও খাতভিত্তিক পরিবর্তন'),
  ('puja', 'পূজার হিসাব', 'প্রতিটি পূজার আয়-ব্যয় ও বছরের তুলনা'),
  ('pronami', 'প্রণামী আদায়', 'ধার্য, আদায় ও বাকি'),
  ('dues', 'বকেয়া', 'মোট বকেয়া ও আদায়ের হার'),
  ('website', 'ওয়েবসাইট পরিচিতি', 'সদস্য, সংবাদ ও ওয়েবসাইটের সুবিধা'),
];

/// অন্য উপস্থাপকেরা কোন অংশগুলো দেখাতে পারবেন
class PresentSettingsTab extends StatefulWidget {
  const PresentSettingsTab({super.key});

  @override
  State<PresentSettingsTab> createState() => _PresentSettingsTabState();
}

class _PresentSettingsTabState extends State<PresentSettingsTab> {
  J? _cfg;
  Map<String, bool> _on = {};
  String _org = '', _interval = '';
  Object? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _take(J d) {
    _cfg = d;
    final s = mapOf(d['sections']);
    _on = {for (final (k, _, _) in presentSections) k: truthy(s[k])};
    _org = str(d['org']);
    _interval = str(d['interval']);
    _error = null;
  }

  Future<void> _load() async {
    try {
      final d = mapOf(await call('GET', '/api/v1/present/config'));
      if (mounted) setState(() => _take(d));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _save() async {
    final sec = numOf(_interval).round();
    if (sec < 5 || sec > 60) return notifyError('স্লাইড বদলের সময় ৫ থেকে ৬০ সেকেন্ডের মধ্যে দিন');
    setState(() => _busy = true);
    try {
      final r = mapOf(await call('PUT', '/api/v1/present/config', {'sections': {...mapOf(_cfg!['sections']), ..._on}, 'interval': sec, 'org': _org.trim()}));
      notifySuccess('সেটিংস সংরক্ষণ হয়েছে');
      if (mounted) setState(() => _take({..._cfg!, ...r}));
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashBody(onRefresh: _load, children: [
        Head('প্রেজেন্টেশন সেটিংস', sub: 'টিভি বা প্রজেক্টরে হিসাব দেখানোর পাতা। আপনি সব কিছু দেখাতে পারেন; অন্যরা শুধু নিচে চালু করা অংশগুলো দেখাতে পারবেন।', actions: [Btn('প্রেজেন্টেশন খুলুন', icon: 'video', iconSize: 16, onTap: () => Navigator.push<void>(context, MaterialPageRoute(builder: (_) => const PresentPage())))]),
        box(
          TR([b('কাউকে প্রেজেন্টেশনের সুযোগ দিতে: '), sp('সদস্য ও যোগাযোগ → ব্যবহারকারী → তাঁর “অনুমতি” → '), b('প্রেজেন্টেশন: দেখা'), sp(' দিন।')], s: 14, lh: 22),
          bg: C.brandA(.05),
          bd: C.brandA(.25),
          r: 16,
          p: pa(16),
          mg: po(b: 16),
        ),
        if (_cfg == null)
          _error != null ? loadFailed(_error!, () => unawaited(_load())) : const Loading()
        else
          formCard([
            vs([T('অন্য উপস্থাপকেরা কী কী দেখাতে পারবেন', s: 17, lh: 26, w: 700), T('বন্ধ করা অংশের হিসাব তাঁদের ফোনেও আসবে না।', s: 14, c: C.muted)], gap: 4),
            vs([
              for (final (k, label, hint) in presentSections)
                box(
                  Check(value: _on[k]!, size: 20, onChange: (v) => setState(() => _on[k] = v), child: vs([T(label, s: 15, w: 600), T(hint, s: 12, c: C.muted)])),
                  bg: _on[k]! ? C.brandA(.04) : null,
                  bd: _on[k]! ? C.brandA(.45) : C.line,
                  r: 12,
                  p: pa(12),
                ),
            ], gap: 8),
            field('সংগঠনের নাম (স্লাইডে দেখাবে)', Input(value: _org, maxLength: 80, onChanged: (v) => _org = v)),
            field('স্লাইড বদলের সময় (সেকেন্ড)', Input(value: _interval, number: true, onChanged: (v) => _interval = v), hint: '৫ থেকে ৬০'),
            saveBtn('সংরক্ষণ করুন', _save, busy: _busy),
            if (truthy(_cfg!['updatedBy'])) T('শেষ পরিবর্তন: ${_cfg!['updatedBy']}', s: 12, c: C.muted),
          ]),
      ]);
}
