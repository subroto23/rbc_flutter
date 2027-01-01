import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/device_files.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/cast/cast_link.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart' hide call;
import 'package:rbc_flutter_professional/features/present/stage.dart';
import 'package:share_plus/share_plus.dart';

/*
 * প্রেজেন্টেশন: কী দেখাবেন বেছে নেওয়া, এই ফোনে পুরো পর্দায় চালানো, টিভির রিমোট হওয়া, আর PDF বা অফলাইন ফাইল নামানো।
 */

const _needs = {
  'system': <String>[],
  'finance': ['summary', 'income', 'expense', 'monthly', 'category'],
  'compare': ['compare'],
  'puja': ['puja', 'pronami'],
  'full': <String>[],
  'website': ['website'],
};
const _look = {
  'system': (Color(0xFF13955F), 'shield'),
  'finance': (Color(0xFF3D4BD6), 'chart'),
  'compare': (Color(0xFF0F86A8), 'up'),
  'puja': (Color(0xFFD9480F), 'lamp'),
  'full': (Color(0xFF17144A), 'doc'),
  'website': (Color(0xFF8B3FD1), 'globe'),
};
const _navy = Color(0xFF17144A), _night = Color(0xFF0D0B26), _gold = Color(0xFFF2C55C);
const _screen = MethodChannel('rbc/screen');
Color _w(double a) => Colors.white.withValues(alpha: a);

/// এই অংশ দেখানোর অনুমতি আছে কি না (সার্ভার না দেখানোর অংশের তথ্যই পাঠায় না)
bool deckAllowed(String deck, Set<String> allowed) => deck == 'system' || (deck == 'full' ? allowed.isNotEmpty : _needs[deck]!.any(allowed.contains));

/// বাছাই করা মাপকাঠি; ফোনে মনে থাকে
class PresentOpts {
  PresentOpts([J j = const {}])
      : deck = _needs.containsKey(j['deck']) ? str(j['deck']) : 'finance',
        cat = const {'all', 'rbc', 'village'}.contains(j['cat']) ? str(j['cat']) : 'all',
        interval = (truthy(j['interval']) ? numOf(j['interval']).toInt() : 12).clamp(5, 60),
        auto = j['auto'] != false,
        years = _ints(j['years']),
        pujas = [for (final p in j['pujas'] is List ? j['pujas'] as List : const []) '$p'],
        pujaYears = {for (final e in mapOf(j['pujaYears']).entries) e.key: _ints(e.value)};

  String deck, cat;
  int interval;
  bool auto;
  List<int> years;
  List<String> pujas;
  Map<String, List<int>> pujaYears;

  static List<int> _ints(Object? v) => [for (final x in v is List ? v : const []) numOf(x).toInt()];

  J toJson() => {'deck': deck, 'cat': cat, 'interval': interval, 'auto': auto, 'years': years, 'pujas': pujas, 'pujaYears': pujaYears};

  /// হিসাবে আর নেই এমন বছর, পূজা বা বন্ধ অংশ বাদ দিয়ে ঠিক করা
  void fix(Set<String> allowed, List<int> all, List<PujaType> types) {
    if (!deckAllowed(deck, allowed)) deck = _needs.keys.firstWhere((k) => deckAllowed(k, allowed));
    years = [for (final y in years) if (all.contains(y)) y];
    if (years.isEmpty) years = all.take(1).toList();
    pujas = [for (final p in pujas) if (types.any((t) => t.key == p)) p];
  }

  List<PujaType> shown(List<PujaType> types) => [for (final t in types) if (pujas.isEmpty || pujas.contains(t.key)) t];

  /// এক পূজার কোন বছরগুলো; কিছু না বাছলে পূজার হিসাবে শেষ বছর, পূর্ণ প্রতিবেদনে উপরের বছরগুলো
  List<int> yearsOf(PujaType t) {
    final own = [for (final y in pujaYears[t.key] ?? const <int>[]) if (t.years.contains(y)) y];
    return own.isNotEmpty ? own : deck == 'puja' && t.years.isNotEmpty ? [t.years.last] : const [];
  }

  J build(List<PujaType> types, String presenter) => {'deck': deck, 'years': years, 'pujas': pujas, 'pujaYears': {for (final t in shown(types)) t.key: yearsOf(t)}, 'cat': cat, 'presenter': presenter};

  bool get tooFew => deck == 'compare' && years.length < 2;
}

class PresentPage extends StatelessWidget {
  const PresentPage({super.key, this.code = ''});

  /// টিভির QR থেকে এলে তার কোড
  final String code;

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(builder: (context) {
          Widget frame(Widget body) => Column(children: [TopBar(title: 'প্রেজেন্টেশন', onBack: () => Navigator.maybePop(context)), ex(body)]);
          if (context.watch<AuthController>().user == null) return frame(const DashBody(children: [Nothing('প্রেজেন্টেশন দেখাতে লগইন করুন')]));
          return WithMe(
            waiting: frame,
            builder: (_, me) => me.can('present:read') ? _Setup(key: ValueKey(me.id), me: me, code: code.replaceAll(RegExp(r'\D'), '')) : frame(const DashBody(children: [Nothing('প্রেজেন্টেশনের অনুমতি নেই', text: 'সুপার এডমিন চাইলে আপনার রোলে এই অনুমতি দিতে পারেন।')])),
          );
        }),
      );
}

enum _Mode { setup, play, tv }

class _Setup extends StatefulWidget {
  const _Setup({super.key, required this.me, required this.code});

  final Me me;
  final String code;

  @override
  State<_Setup> createState() => _SetupState();
}

class _SetupState extends State<_Setup> {
  static const _store = FlutterSecureStorage();

  final _stage = Stage();

  /// একটিই ওয়েবভিউ: এক পাতা থেকে অন্য পাতায় গেলে সরে বসে, নতুন করে তৈরি হয় না
  late final _view = StageView(_stage, key: GlobalKey());
  PresentOpts _o = PresentOpts();
  Set<String> _allowed = const {};
  _Mode _mode = _Mode.setup;
  Object? _error;
  DateTime? _offline;
  bool _fixed = false, _files = false;
  String _busy = '', _tv = '';
  Timer? _save;

  @override
  void initState() {
    super.initState();
    _stage.addListener(_changed);
    _load();
  }

  @override
  void dispose() {
    _save?.cancel();
    _stage.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {
      if (_stage.error.isNotEmpty) _error = UiError(_stage.error);
    });
    if (_stage.ready && !_fixed) {
      _fixed = true;
      _o.fix(_allowed, _stage.years, _stage.types);
      _build(keep: false);
      if (widget.code.length == 6) setState(() => _mode = _Mode.tv);
    }
  }

  /// হিসাব আনা; ইন্টারনেট না থাকলে এই মানুষটির শেষবার দেখা কপি
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final saved = mapOf(jsonDecode(await _store.read(key: 'present') ?? '{}')), mine = saved['who'] == widget.me.email;
      J data;
      try {
        data = mapOf((await ApiClient.instance.dio.get<dynamic>('/api/v1/present/data')).data);
        _offline = null;
        unawaited(_store.write(key: 'present', value: jsonEncode({'who': widget.me.email, 'at': DateTime.now().toIso8601String(), 'data': data, 'opts': mine ? saved['opts'] : null})).catchError((Object e) => debugPrint('present: $e')));
      } on DioException catch (e) {
        if (e.response != null || !mine || saved['data'] is! Map) rethrow;
        data = mapOf(saved['data']);
        _offline = DateTime.tryParse(str(saved['at']));
      }
      if (!mounted) return;
      if (mine) _o = PresentOpts(mapOf(saved['opts']));
      _allowed = {for (final a in data['allowed'] is List ? data['allowed'] as List : const []) '$a'};
      _fixed = false;
      await _stage.open(data);
      final link = (await CastApi.saved()).link;
      if (mounted) setState(() => _tv = link?.code ?? '');
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _build({bool keep = true}) {
    _stage.build({..._o.build(_stage.types, widget.me.name.isEmpty ? widget.me.email : widget.me.name), 'keep': keep});
    _save?.cancel();
    _save = Timer(const Duration(seconds: 1), () async {
      try {
        final saved = mapOf(jsonDecode(await _store.read(key: 'present') ?? '{}'));
        if (saved['who'] == widget.me.email) await _store.write(key: 'present', value: jsonEncode({...saved, 'opts': _o.toJson()}));
      } catch (e) {
        debugPrint('present: $e');
      }
    });
  }

  void _set(VoidCallback change, {bool rebuild = true}) {
    setState(change);
    if (rebuild) _build(keep: false);
  }

  void _toggle<X>(List<X> list, X v) => list.contains(v) ? list.remove(v) : list.add(v);

  Future<void> _enter(_Mode m) async {
    _stage.play(false, _o.interval);
    setState(() => _mode = m);
  }

  Future<void> _leave() async {
    _stage
      ..play(false, _o.interval)
      ..black(false);
    final link = (await CastApi.saved()).link;
    if (mounted) {
      setState(() {
        _tv = link?.code ?? '';
        _mode = _Mode.setup;
      });
    }
  }

  Future<void> _export(bool pdf) async {
    setState(() => _busy = pdf ? 'PDF তৈরি হচ্ছে…' : 'ফাইল তৈরি হচ্ছে…');
    _stage.play(false, _o.interval);
    try {
      final ys = [..._o.years]..sort(), span = const {'website', 'system'}.contains(_o.deck) ? '' : ys.length > 1 ? '${ys.first}-${ys.last}' : '${ys.firstOrNull ?? ''}';
      final name = '${niceFileName('প্রেজেন্টেশন - ${_stage.decks[_o.deck]?.$1 ?? ''}', detail: span)}.${pdf ? 'pdf' : 'html'}', mime = pdf ? 'application/pdf' : 'text/html';
      final file = File('${(await getTemporaryDirectory()).path}/rbc-present.${pdf ? 'pdf' : 'html'}');
      if (pdf) {
        final pages = await _stage.pages((done, all) {
          if (mounted) setState(() => _busy = 'PDF: ${bn(done)}/${bn(all)} স্লাইড');
        });
        await file.writeAsBytes(await compute((List<Uint8List> p) => jpegPdf(p, 1920, 1080), pages));
      } else {
        await file.writeAsString(await _stage.offline());
      }
      if (await DeviceFiles.saveToDownloads(file, name, mime) == null) {
        await Share.shareXFiles([XFile(file.path, mimeType: mime)], subject: name);
      } else {
        notifySuccess(pdf ? 'PDF Downloads-এ নামানো হয়েছে' : 'Downloads-এ নামানো হয়েছে। ইন্টারনেট ছাড়াই যেকোনো ব্রাউজারে খুলুন।');
      }
      if (mounted) setState(() => _files = false);
    } catch (e) {
      notifyError(e, 'ফাইল তৈরি করা যায়নি, আবার চেষ্টা করুন');
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  // ---------- বাছাইয়ের অংশ ----------
  Widget _step(String title, Widget child, {String hint = ''}) => panel(vs([vs([T(title, s: 16, w: 700), if (hint.isNotEmpty) T(hint, s: 12.5, c: C.muted)], gap: 3), child], gap: 12), p: pa(16));

  Widget _pill(String label, bool on, VoidCallback onTap, {Color? tone}) => Tap(
        onTap: onTap,
        child: box(T(label, s: 14.5, w: 600, c: on ? Colors.white : C.ink, align: TextAlign.center), bg: on ? tone ?? C.solid : null, bd: on ? tone ?? C.solid : C.line, r: 12, p: pd(14, 9)),
      );

  Widget _deck(String k) {
    final ok = deckAllowed(k, _allowed), on = _o.deck == k;
    final (tone, icon) = _look[k]!;
    final (title, text) = _stage.decks[k] ?? ('', '');
    return Opacity(
      opacity: ok ? 1 : .45,
      child: Tap(
        onTap: ok ? () => _set(() => _o.deck = k) : null,
        child: box(
          hs([
            iconBox(icon, size: 42, icon_: 20, r: 13, bg: tone, c: Colors.white),
            ex(vs([T(title, s: 15.5, w: 700), T(ok ? text : 'সুপার এডমিন এই অংশটি আপনার জন্য চালু করেননি', s: 12.5, lh: 18, c: C.muted, max: 2)])),
            if (on) Ic('check', size: 19, c: tone),
          ], gap: 12),
          bd: on ? tone : C.line,
          bw: on ? 2 : 1,
          bg: on ? tone.withValues(alpha: .06) : null,
          r: 16,
          p: pa(12),
        ),
      ),
    );
  }

  Widget _years() {
    final all = _stage.years;
    bool same(List<int> a) => a.length == _o.years.length && a.every(_o.years.contains);
    return _step(
      'কোন কোন বছর',
      all.isEmpty
          ? T('এখনো কোনো হিসাব যোগ করা হয়নি।', s: 14, c: C.muted)
          : vs([
              hScroll([
                for (final (label, n) in const [('এ বছর', 1), ('শেষ ২ বছর', 2), ('শেষ ৩ বছর', 3), ('শেষ ৫ বছর', 5), ('সব বছর', 999)])
                  if (n == 1 || n <= all.length || n == 999 && all.length > 1) _pill(label, same(all.take(n).toList()), () => _set(() => _o.years = all.take(n).toList())),
              ], gap: 8),
              grid([for (final y in all) _pill(bnDigits(y), _o.years.contains(y), () => _set(() => _toggle(_o.years, y)))], cols: 4),
              if (_o.tooFew) T('তুলনার জন্য অন্তত ২টি বছর বাছুন।', s: 13.5, c: C.danger),
            ], gap: 12),
      hint: _o.years.length > 1 ? '${bn(_o.years.length)}টি বছর পর পর দেখাবে, শেষে সব বছরের তুলনা' : 'একাধিক বছর বাছলে পর পর দেখাবে এবং শেষে তুলনা হবে',
    );
  }

  Widget _pujas() {
    const tones = [Color(0xFFD9480F), Color(0xFFB5179E), Color(0xFFC2410C), Color(0xFF7048E8), Color(0xFF0B7285)];
    return _step(
      'কোন পূজা, কোন বছর',
      vs([
        wr([
          _pill('সব পূজা', _o.pujas.isEmpty, () => _set(() => _o.pujas = []), tone: tones.first),
          for (final t in _stage.types) _pill(t.label, _o.pujas.contains(t.key), () => _set(() => _toggle(_o.pujas, t.key)), tone: tones.first),
        ], gap: 8),
        for (final (i, t) in _o.shown(_stage.types).indexed)
          box(
            vs([
              hs([
                ex(T(t.label, s: 14.5, w: 700)),
                if (t.years.length > 1) Tap(onTap: () => _set(() => _o.pujaYears[t.key] = [...t.years]), child: chip('সব বছর', 'muted')),
              ]),
              wr([
                for (final y in t.years.reversed)
                  _pill(bnDigits(y), _o.yearsOf(t).contains(y), () => _set(() {
                        final now = [..._o.yearsOf(t)];
                        _toggle(now, y);
                        _o.pujaYears[t.key] = now;
                      }), tone: tones[i % 5]),
              ], gap: 8),
              if (_o.deck == 'full' && _o.yearsOf(t).isEmpty) T('কিছু না বাছলে উপরের বছরগুলো দেখাবে', s: 12, c: C.muted),
            ], gap: 9),
            bd: C.line,
            r: 14,
            p: pa(12),
          ),
      ], gap: 12),
      hint: 'প্রতিটি পূজা আলাদা অংশে দেখাবে',
    );
  }

  Widget _preview() {
    final s = _stage.slides, i = _stage.index;
    Widget arrow(IconData icon, String label, int by) => Tap(onTap: () => _stage.go(i + by), label: label, child: box(Center(child: Icon(icon, color: Colors.white, size: 24)), w: 44, h: 40, r: 12, bg: _w(.12)));
    return Container(
      color: _navy,
      padding: pa(10),
      child: vs([
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .34),
          child: Center(heightFactor: 1, child: AspectRatio(aspectRatio: 16 / 9, child: ClipRRect(borderRadius: BorderRadius.circular(12), child: _view))),
        ),
        hs([
          arrow(Icons.chevron_left_rounded, 'আগের স্লাইড', -1),
          ex(vs([
            T(i < s.length ? s[i].title : 'স্লাইড তৈরি হচ্ছে…', s: 14, w: 600, c: Colors.white, max: 1, align: TextAlign.center),
            if (s.isNotEmpty) T('স্লাইড ${bn(i + 1)} / ${bn(s.length)}', s: 12, c: _w(.65), align: TextAlign.center),
          ])),
          arrow(Icons.chevron_right_rounded, 'পরের স্লাইড', 1),
        ], gap: 8),
      ], gap: 8),
    );
  }

  Widget _setup() {
    final ready = _stage.ready, deck = _o.deck;
    return Column(children: [
      TopBar(title: 'প্রেজেন্টেশন', subtitle: 'সভা ও অনুষ্ঠানে হিসাব দেখান', onBack: () => Navigator.maybePop(context), right: [if (ready) IconBtn(onTap: () => setState(() => _files = true), icon: 'download', iconSize: 20, size: 40, label: 'ফাইল নামান')]),
      if (_error == null) _preview(),
      ex(DashBody(children: [
        if (_error != null)
          loadFailed(_error!, _load)
        else if (!ready)
          const Loading(rows: 4)
        else
          vs([
            if (_offline != null) note('ইন্টারনেট নেই, তাই ${dateBn(_offline!.toIso8601String(), Df.dmyt)} এর হিসাব দিয়ে স্লাইড তৈরি হয়েছে।'),
            _step('কী দেখাবেন', vs([for (final k in _needs.keys) _deck(k)], gap: 8)),
            if (!const {'website', 'puja', 'system'}.contains(deck)) _years(),
            if (const {'puja', 'full'}.contains(deck) && _stage.types.isNotEmpty) _pujas(),
            if (const {'finance', 'compare', 'full'}.contains(deck))
              _step('কোন হিসাব', segmented(const {'all': 'ক্লাব ও গ্রাম', 'rbc': 'ক্লাব', 'village': 'গ্রাম'}, _o.cat, (v) => _set(() => _o.cat = v))),
            _step(
              'স্লাইড বদলের সময়',
              vs([
                Check(value: _o.auto, size: 20, label: 'নিজে থেকে এগোবে', onChange: (v) => _set(() => _o.auto = v, rebuild: false)),
                if (_o.auto)
                  hs([
                    ex(Slider(min: 5, max: 60, divisions: 55, value: _o.interval.toDouble(), activeColor: C.solid, onChanged: (v) => _set(() => _o.interval = v.round(), rebuild: false))),
                    T('${bn(_o.interval)} সেকেন্ড', s: 14, w: 700),
                  ], gap: 8),
              ], gap: 8),
            ),
          ], gap: 14),
      ])),
      if (ready && _error == null)
        box(
          hs([
            ex(Btn('এই ফোনে শুরু', icon: 'video', full: true, p: pd(8, 13), s: 15, onTap: _o.tooFew ? null : () => _enter(_Mode.play))),
            ex(Btn(_tv.isEmpty ? 'টিভিতে দেখান' : 'টিভি ${bnDigits(_tv)}', icon: 'cast', full: true, p: pd(8, 13), s: 15, bg: const Color(0xFF0F86A8), onTap: _o.tooFew ? null : () => _enter(_Mode.tv))),
          ], gap: 10),
          bg: C.surface,
          border: topLine(),
          p: po(l: 16, r: 16, t: 10, b: 10 + MediaQuery.paddingOf(context).bottom),
        ),
    ]);
  }

  Widget _download() => Sheet(
        onClose: () => _busy.isEmpty ? setState(() => _files = false) : null,
        title: 'ফাইল নামান',
        child: vs([
          for (final (pdf, icon, title, text) in const [(true, 'doc', 'PDF', 'প্রিন্ট বা হোয়াটসঅ্যাপে পাঠানোর জন্য, প্রতি পাতায় এক স্লাইড'), (false, 'globe', 'অফলাইন ফাইল', 'ল্যাপটপ টিভিতে লাগিয়ে ইন্টারনেট ছাড়াই চালানোর জন্য')])
            Tap(
              onTap: _busy.isNotEmpty || _o.tooFew ? null : () => _export(pdf),
              child: box(hs([iconBox(icon, size: 42, icon_: 20, r: 13, bg: C.brandA(.1), c: C.brand), ex(vs([T(title, s: 16, w: 700), T(text, s: 12.5, c: C.muted)])), Ic('download', size: 18, c: C.brand)], gap: 12), bd: C.line, r: 16, p: pa(14)),
            ),
          if (_busy.isNotEmpty) hs([const Spin(), T(_busy, s: 14, c: C.muted)], gap: 10),
        ], gap: 10),
      );

  @override
  Widget build(BuildContext context) => switch (_mode) {
        _Mode.play => _Play(stage: _stage, view: _view, opts: _o, onExit: _leave),
        _Mode.tv => _Remote(stage: _stage, view: _view, opts: _o, code: widget.code, onExit: _leave),
        // ফাইল তৈরির সময় মঞ্চটি পর্দায় থাকতে হয়, তাই শিট উপরে ভাসে
        _Mode.setup => Stack(children: [Positioned.fill(child: _setup()), if (_files) _download()]),
      };
}

/// সব স্লাইডের তালিকা: অংশ অনুযায়ী, চাপলে সেখানে
Widget _slideList(Stage stage, void Function(int) onPick) {
  final rows = <Widget>[];
  var section = '';
  for (final (i, s) in stage.slides.indexed) {
    if (s.section != section) {
      section = s.section;
      rows.add(Padding(padding: po(t: rows.isEmpty ? 0 : 10, b: 2), child: hs([box(null, w: 10, h: 10, r: 10, bg: s.color), ex(T(section, s: 13, w: 600, c: _w(.65)))], gap: 8)));
    }
    final on = i == stage.index;
    rows.add(Tap(
      onTap: () => onPick(i),
      child: box(hs([SizedBox(width: 28, child: T(bn(i + 1), s: 13, c: on ? _navy : _w(.6), align: TextAlign.center)), ex(T(s.title, s: 14.5, w: s.divider ? 700 : 400, c: on ? _navy : Colors.white, max: 2))], gap: 8), bg: on ? _gold : _w(.07), r: 12, p: pd(10, 10)),
    ));
  }
  return vs(rows, gap: 6);
}

void _keepOn(bool on) => unawaited(_screen.invokeMethod<void>('keepOn', on).catchError((Object _) {}));

/// এই ফোনে পুরো পর্দায় চালানো
class _Play extends StatefulWidget {
  const _Play({required this.stage, required this.view, required this.opts, required this.onExit});

  final Stage stage;
  final Widget view;
  final PresentOpts opts;
  final VoidCallback onExit;

  @override
  State<_Play> createState() => _PlayState();
}

class _PlayState extends State<_Play> {
  final _keys = FocusNode();
  bool _ui = true, _wide = true, _black = false, _list = false;
  Timer? _hide;

  Stage get _s => widget.stage;

  @override
  void initState() {
    super.initState();
    _keepOn(true);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _turn(true);
    // পর্দা ঘুরে স্থির হওয়ার পর শুরু থেকে
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _s.go(0);
      _s.play(widget.opts.auto, widget.opts.interval);
    });
    _poke();
  }

  @override
  void dispose() {
    _hide?.cancel();
    _keys.dispose();
    _keepOn(false);
    SystemChrome.setPreferredOrientations(const []);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _turn(bool wide) {
    _wide = wide;
    SystemChrome.setPreferredOrientations(wide ? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight] : const [DeviceOrientation.portraitUp]);
  }

  void _poke() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted && !_list) setState(() => _ui = false);
    });
  }

  void _act(VoidCallback f) {
    f();
    setState(() => _ui = true);
    _poke();
  }

  void _setBlack(bool on) {
    _black = on;
    _s.black(on);
  }

  /// ব্লুটুথ কিবোর্ড বা স্লাইড বদলানোর রিমোট
  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if ({LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.pageDown, LogicalKeyboardKey.mediaTrackNext}.contains(k)) {
      _act(() => _s.go(_s.index + 1));
    } else if ({LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.pageUp, LogicalKeyboardKey.mediaTrackPrevious}.contains(k)) {
      _act(() => _s.go(_s.index - 1));
    } else if ({LogicalKeyboardKey.space, LogicalKeyboardKey.enter, LogicalKeyboardKey.mediaPlayPause}.contains(k)) {
      _act(() => _s.play(!_s.playing, widget.opts.interval));
    } else if (k == LogicalKeyboardKey.keyB || k == LogicalKeyboardKey.period) {
      _act(() => _setBlack(!_black));
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget _btn(IconData icon, String label, VoidCallback onTap, {bool strong = false}) => Tap(
        onTap: () => _act(onTap),
        label: label,
        child: box(Center(child: Icon(icon, size: 25, color: strong ? _navy : Colors.white)), w: 50, h: 46, r: 14, bg: strong ? _gold : _w(.18)),
      );

  @override
  Widget build(BuildContext context) => BackLayer(
        open: true,
        onBack: () => _list ? setState(() => _list = false) : widget.onExit(),
        child: Focus(
          focusNode: _keys,
          autofocus: true,
          onKeyEvent: _key,
          child: ColoredBox(
            color: const Color(0xFF121027),
            child: Stack(children: [
              Positioned.fill(child: widget.view),
              // বাঁ ৩০% চাপলে আগের, ডান ৩০% চাপলে পরের; মাঝে চাপলে বোতাম দেখা যায়
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final x = d.globalPosition.dx / MediaQuery.sizeOf(context).width;
                    if (x < .3) return _act(() => _s.go(_s.index - 1));
                    if (x > .7) return _act(() => _s.go(_s.index + 1));
                    setState(() => _ui = !_ui);
                    _poke();
                  },
                  onHorizontalDragEnd: (d) {
                    final v = d.primaryVelocity ?? 0;
                    if (v.abs() > 150) _act(() => _s.go(_s.index + (v < 0 ? 1 : -1)));
                  },
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: IgnorePointer(
                  ignoring: !_ui,
                  child: AnimatedOpacity(
                    opacity: _ui ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Container(
                      padding: po(l: 12, r: 12, t: 36, b: 12 + MediaQuery.paddingOf(context).bottom),
                      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xCC000000), Color(0x00000000)])),
                      child: wr([
                        _btn(Icons.close_rounded, 'বের হোন', widget.onExit),
                        _btn(Icons.list_rounded, 'সব স্লাইড', () => _list = true),
                        _btn(Icons.skip_previous_rounded, 'আগের স্লাইড', () => _s.go(_s.index - 1)),
                        _btn(_s.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, _s.playing ? 'থামান' : 'চালান', () => _s.play(!_s.playing, widget.opts.interval), strong: true),
                        _btn(Icons.skip_next_rounded, 'পরের স্লাইড', () => _s.go(_s.index + 1)),
                        _btn(_black ? Icons.visibility_rounded : Icons.visibility_off_rounded, _black ? 'পর্দা দেখান' : 'কালো পর্দা', () => _setBlack(!_black)),
                        _btn(Icons.screen_rotation_rounded, 'পর্দা ঘোরান', () => _turn(!_wide)),
                        box(T('${bn(_s.index + 1)} / ${bn(_s.slides.length)}', s: 14, w: 600, c: Colors.white), bg: _w(.18), r: 14, p: pd(12, 12)),
                      ], gap: 8, m: WrapAlignment.center),
                    ),
                  ),
                ),
              ),
              if (_list)
                Positioned.fill(
                  child: ColoredBox(
                    color: _night,
                    child: SafeArea(
                      child: Column(children: [
                        Padding(padding: pd(16, 8), child: hs([ex(T('সব স্লাইড (${bn(_s.slides.length)}টি)', s: 18, w: 700, c: Colors.white)), _btn(Icons.close_rounded, 'বন্ধ', () => _list = false)])),
                        ex(SingleChildScrollView(
                          padding: pa(16),
                          child: _slideList(_s, (i) => _act(() {
                                _list = false;
                                _s.go(i);
                              })),
                        )),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

/// ফোন = টিভির রিমোট: কোড দিয়ে জোড়া, তারপর স্লাইড বদলানো ও কী বলবেন তা দেখা
class _Remote extends StatefulWidget {
  const _Remote({required this.stage, required this.view, required this.opts, required this.code, required this.onExit});

  final Stage stage;
  final Widget view;
  final PresentOpts opts;
  final String code;
  final VoidCallback onExit;

  @override
  State<_Remote> createState() => _RemoteState();
}

class _RemoteState extends State<_Remote> {
  final _code = TextEditingController();
  CastLink? _link;
  bool _boot = true, _busy = false, _paired = false, _black = false, _tv = true;
  Timer? _poll;
  Future<void> _queue = Future.value();

  Stage get _s => widget.stage;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
    _start();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _code.dispose();
    _keepOn(false);
    super.dispose();
  }

  Future<void> _start() async {
    final s = await CastApi.saved();
    if (!mounted) return;
    _link = s.link;
    _code.text = widget.code.isNotEmpty ? widget.code.substring(0, math.min(6, widget.code.length)) : s.code;
    setState(() => _boot = false);
    // আগে থেকে যুক্ত থাকলে কোড না চেয়েই স্লাইড পাঠানো
    if (_link?.code == _code.text) await _pair();
  }

  Future<J> _call(String method, String path, [J? body]) async {
    final token = _link?.code == _code.text ? _link?.token : null;
    final r = await ApiClient.instance.dio.request<dynamic>('/api/v1/present/$path', data: body, options: Options(method: method, headers: {if (token != null) 'x-cast-token': token}, sendTimeout: const Duration(seconds: 30), receiveTimeout: const Duration(seconds: 20)));
    return mapOf(r.data);
  }

  Future<void> _pair() async {
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text)) return notifyError(const UiError('টিভির পর্দায় দেখানো ৬ অঙ্কের কোডটি দিন'));
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      final r = await _call('POST', 'pair', {'code': _code.text});
      if (truthy(r['token'])) _link = await CastApi.remember(_code.text, str(r['token']));
      final deck = await _s.deck();
      await _call('PUT', 'session/${_code.text}', {'deck': deck, 'state': {'slide': 0, 'playing': widget.opts.auto, 'interval': widget.opts.interval}});
      if (!mounted) return;
      _s
        ..go(0)
        ..play(widget.opts.auto, widget.opts.interval);
      setState(() => _paired = _tv = true);
      _keepOn(true);
      _poll = Timer.periodic(const Duration(seconds: 3), (_) => _check());
      notifySuccess('টিভিতে স্লাইড চলছে');
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 404) await CastApi.forget();
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _lost(Object e, String gone) {
    if (!mounted) return;
    final status = e is DioException ? e.response?.statusCode : null;
    if (status != 403 && status != 404) return setState(() => _tv = false);
    _poll?.cancel();
    _keepOn(false);
    unawaited(CastApi.forget());
    _s.play(false, widget.opts.interval);
    setState(() {
      _link = null;
      _paired = false;
    });
    notifyError(UiError(gone));
  }

  Future<void> _check() async {
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.paused) return;
    try {
      final r = await _call('GET', 'session/${_code.text}');
      if (mounted && _paired) setState(() => _tv = r['tvOnline'] == true);
    } catch (e) {
      if (_paired) _lost(e, 'টিভির সংযোগ শেষ হয়েছে (টিভি থেকে বিচ্ছিন্ন করা হয়েছে বা অন্য ফোন যুক্ত হয়েছে)।');
    }
  }

  /// একটির পর একটি পাঠানো হয়, তাই দ্রুত চাপলেও টিভিতে শেষ চাপটিই থাকে
  void _send() {
    final state = {'interval': widget.opts.interval, 'black': _black, 'playing': _s.playing, 'slide': _s.index};
    _queue = _queue.then((_) async {
      if (!_paired) return;
      try {
        final r = await _call('PUT', 'session/${_code.text}', {'state': state});
        if (mounted) setState(() => _tv = r['tvOnline'] == true);
      } catch (e) {
        _lost(e, e is DioException && e.response?.statusCode == 403 ? 'এই টিভি এখন অন্য একটি ফোন থেকে চালানো হচ্ছে।' : 'টিভির সংযোগ শেষ হয়ে গেছে। টিভির কোড দেখে আবার যুক্ত হন।');
      }
    });
  }

  void _go(int i) {
    _s.go(i);
    _send();
  }

  void _dark() {
    setState(() => _black = !_black);
    _s.black(_black);
    _send();
  }

  Future<void> _end() async {
    if (!await confirmAction(title: 'টিভি থেকে বিচ্ছিন্ন করবেন?', text: 'টিভি আবার কোডের পর্দায় ফিরবে।', confirmText: 'হ্যাঁ, বিচ্ছিন্ন করুন')) return;
    _poll?.cancel();
    try {
      await _call('DELETE', 'session/${_code.text}');
    } catch (e) {
      debugPrint('present: $e');
    }
    await CastApi.forget();
    if (mounted) widget.onExit();
  }

  Widget _big(String label, VoidCallback onTap, {bool strong = false, double v = 17, double s = 17}) => Tap(onTap: onTap, child: box(Center(child: T(label, s: s, w: 700, c: strong ? _navy : Colors.white)), bg: strong ? _gold : _w(.13), r: 16, p: pd(6, v)));

  Widget _ask() => SingleChildScrollView(
        padding: po(l: 20, r: 20, t: 20, b: 30 + MediaQuery.viewInsetsOf(context).bottom),
        child: box(
          vs([
            const Center(child: Icon(Icons.tv_rounded, size: 56, color: _gold)),
            T('টিভির সাথে জোড়া দিন', s: 22, w: 700, c: Colors.white, align: TextAlign.center),
            T('১. টিভির ব্রাউজারে খুলুন: rbcweb.site/tv\n২. টিভিতে যে ৬ অঙ্কের কোড আসবে, নিচে লিখুন', s: 15, lh: 26, c: _w(.85)),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: ts(32, w: 700, c: Colors.white).copyWith(letterSpacing: 12),
              cursorColor: _gold,
              onSubmitted: (_) => _pair(),
              decoration: InputDecoration(
                counterText: '',
                filled: true,
                fillColor: _w(.1),
                hintText: '••••••',
                hintStyle: ts(32, c: _w(.3)).copyWith(letterSpacing: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _gold, width: 2)),
              ),
            ),
            Btn(_busy ? 'টিভিতে পাঠানো হচ্ছে…' : 'টিভিতে দেখান', busy: _busy, full: true, bg: _gold, c: _navy, p: pd(16, 15), s: 17, onTap: _busy || _code.text.length != 6 ? null : _pair),
          ], gap: 16),
          bg: _navy,
          r: 24,
          p: pa(22),
        ),
      );

  Widget _panel() {
    final i = _s.index, s = i < _s.slides.length ? _s.slides[i] : null;
    return ListView(padding: po(l: 14, r: 14, t: 12, b: 24 + MediaQuery.paddingOf(context).bottom), children: [
      hs([
        ex(_big('আগের', () => _go(i - 1))),
        ex(_big(_s.playing ? 'থামান' : 'চালান', () {
          _s.play(!_s.playing, widget.opts.interval);
          _send();
        }, strong: true)),
        ex(_big('পরের', () => _go(i + 1))),
      ], gap: 8),
      gapH(8),
      hs([ex(_big(_black ? 'টিভিতে দেখান' : 'টিভি কালো করুন', _dark, v: 11, s: 14)), ex(_big('শুরুতে ফিরুন', () => _go(0), v: 11, s: 14))], gap: 8),
      gapH(12),
      box(vs([const T('কী বলবেন (শুধু আপনার ফোনে দেখা যায়)', s: 12.5, w: 700, c: Color(0xFFA16207)), T(s == null || s.note.isEmpty ? '—' : s.note, s: 17, lh: 28, c: const Color(0xFF1C1B29))], gap: 5), bg: const Color(0xFFFFF8E6), r: 16, p: pa(15)),
      gapH(18),
      T('সব স্লাইড (${bn(_s.slides.length)}টি), চাপলে সেখানে যাবে', s: 13, c: _w(.6)),
      gapH(8),
      _slideList(_s, _go),
    ]);
  }

  @override
  Widget build(BuildContext context) => BackLayer(
        open: true,
        onBack: widget.onExit,
        child: ColoredBox(
          color: _night,
          child: Column(children: [
            Container(
              padding: po(l: 8, r: 12, t: MediaQuery.paddingOf(context).top + 6, b: 6),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _w(.1)))),
              child: hs([
                Tap(onTap: widget.onExit, label: 'ফিরে যান', child: const SizedBox.square(dimension: 44, child: Icon(Icons.arrow_back_rounded, color: Colors.white))),
                if (_paired) box(null, w: 11, h: 11, r: 11, bg: _tv ? const Color(0xFF4ADE80) : const Color(0xFFF87171)),
                ex(T(!_paired ? 'টিভিতে দেখান' : _tv ? 'টিভি সংযুক্ত, কোড ${bnDigits(_code.text)}' : 'টিভির সাড়া নেই (টিভির ইন্টারনেট দেখুন)', s: 15, w: 600, c: Colors.white, max: 2)),
                if (_paired) Tap(onTap: _end, child: box(const T('বিচ্ছিন্ন', s: 13.5, w: 700, c: Colors.white), bg: const Color(0xCCEF4444), r: 10, p: pd(12, 8))),
              ], gap: 8),
            ),
            Padding(
              padding: po(l: 14, r: 14, t: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .32),
                child: Center(heightFactor: 1, child: AspectRatio(aspectRatio: 16 / 9, child: ClipRRect(borderRadius: BorderRadius.circular(14), child: widget.view))),
              ),
            ),
            ex(_boot ? const Center(child: CircularProgressIndicator(color: _gold)) : _paired ? _panel() : _ask()),
          ]),
        ),
      );
}
