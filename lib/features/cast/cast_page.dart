import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/cast/cast_link.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/bars.dart';

const _gold = Color(0xFFE0A526), _navy = Color(0xFF1B1760), _cream = Color(0xFFFFE7B3);

/// হলুদ বা বাছাই করা বোতামের লেখার রং; বাকি সব লাইট/ডার্ক অনুযায়ী
Color get _ink => dl(RbcColors.primary, Colors.white);
Color get _pick => dl(RbcColors.deep, Colors.white);
Color get _onPick => dl(Colors.white, _navy);
Color get _hint => dl(C.accent, _cream);
Color _w(double a) => _ink.withValues(alpha: a);
Widget _t(String s, {double size = 15, double a = 1, FontWeight w = FontWeight.w400, Color? c, TextAlign? align, int? max}) => T(s, s: size, lh: size * 1.5, w: w.value, c: c ?? _w(a), align: align, max: max);

/// ফোন = টিভির রিমোট। টিভির পর্দার কোড একবার দিলেই এই ফোনে সংযোগ মনে থাকে।
class CastScreen extends StatefulWidget {
  const CastScreen({super.key, this.code = '', this.from = ''});

  final String code;

  /// যে পাতা থেকে এসেছে, সেটি টিভিতে দেখানোর জন্য
  final String from;

  @override
  State<CastScreen> createState() => _CastScreenState();
}

class _CastScreenState extends State<CastScreen> {
  CastLink? _link;
  bool _boot = true;
  String _note = '', _code = '', _name = '';
  late final String _from = castable(widget.from) && widget.from != '/' ? widget.from : '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final s = await CastApi.saved(), asked = widget.code.replaceAll(RegExp(r'\D'), '');
    var link = asked.isEmpty || asked == s.link?.code ? s.link : null;
    if (link != null) {
      try {
        await CastApi.call('GET', link.code, token: link.token);
      } on CastError catch (e) {
        if (e.gone) {
          await CastApi.forget();
          link = null;
          _note = 'আগের সংযোগটি শেষ হয়ে গেছে। টিভিতে কোড দেখা গেলে নিচের বোতামে আবার যুক্ত হন।';
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _link = link;
      _code = asked.isEmpty ? s.code : asked.substring(0, math.min(6, asked.length));
      _name = s.name;
      _boot = false;
    });
  }

  void _gone(String note) {
    CastApi.forget();
    if (mounted) {
      setState(() {
        _code = _link?.code ?? _code;
        _link = null;
        _note = note;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: dl(C.surface2, const Color(0xFF0D0A33)),
          body: Container(
            decoration: BoxDecoration(gradient: C.dark ? const RadialGradient(center: Alignment(-.6, -1), radius: 1.5, colors: [Color(0xFF3B2FC9), _navy, Color(0xFF0D0A33)], stops: [0, .45, 1]) : null),
            child: SafeArea(
              top: false,
              child: Column(children: [
                TopBar(title: 'টিভির রিমোট', onBack: () => Navigator.maybePop(context)),
                Expanded(
                  child: _boot
                      ? const Center(child: CircularProgressIndicator(color: _gold))
                      : _link == null
                          ? _Pair(code: _code, asked: widget.code.isNotEmpty, name: _name, from: _from, note: _note, onPaired: (l) => setState(() => _link = l))
                          : CastRemote(key: ValueKey(_link!.token), link: _link!, from: _from, onGone: _gone),
                ),
              ]),
            ),
          ),
        ),
      );
}

InputDecoration _field(String hint, {required bool white}) {
  OutlineInputBorder b(Color c, double w) => OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c, width: w));
  return InputDecoration(
    filled: true,
    counterText: '',
    fillColor: white ? Colors.white : _w(.1),
    hintText: hint,
    hintStyle: ts(white ? 34 : 15, c: white ? Colors.black26 : _w(.4)).copyWith(letterSpacing: white ? 12 : null),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: b(white ? dl(C.line, Colors.transparent) : _w(.2), 1),
    focusedBorder: b(_gold, white ? 4 : 2),
  );
}

class _Pair extends StatefulWidget {
  const _Pair({required this.code, required this.asked, required this.name, required this.from, required this.note, required this.onPaired});

  final String code, name, from, note;
  final bool asked;
  final ValueChanged<CastLink> onPaired;

  @override
  State<_Pair> createState() => _PairState();
}

class _PairState extends State<_Pair> {
  late final _code = TextEditingController(text: widget.code), _name = TextEditingController(text: widget.name);
  late String _err = widget.note;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_code.text.length != 6) return setState(() => _err = 'টিভির পর্দায় যে ৬ অঙ্কের কোড আছে সেটি দিন');
    setState(() {
      _busy = true;
      _err = '';
    });
    try {
      final l = await CastApi.pair(_code.text, _name.text.trim(), widget.from);
      HapticFeedback.mediumImpact();
      if (mounted) widget.onPaired(l);
    } on CastError catch (e) {
      if (mounted) setState(() => _err = e.status == 404 ? 'এই কোডে কোনো টিভি পাওয়া যায়নি। টিভির পর্দার কোডটি আবার দেখুন।' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final again = !widget.asked && widget.code.isNotEmpty && _code.text == widget.code, ready = _code.text.length == 6 && !_busy;
    Widget gap(double h) => SizedBox(height: h);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
      Row(children: [
        Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(color: _w(.15), borderRadius: BorderRadius.circular(16)), child: const Text('📺', style: TextStyle(fontSize: 24))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_t('টিভির রিমোট', size: 24, w: FontWeight.w700), _t('একবার যুক্ত করলেই ফোনটি টিভির রিমোট · লগইন লাগে না', size: 14, a: .7)])),
      ]),
      gap(24),
      if (!again) ...[
        for (final (i, s) in ['টিভির ব্রাউজারে ${Uri.parse(AppConfig.websiteUrl).host.replaceFirst('www.', '')}/tv খুলুন', 'টিভির পর্দায় একটি ৬ অঙ্কের কোড আসবে', 'কোডটি নিচে লিখে যুক্ত করুন'].indexed)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: _card(16),
            child: Row(children: [
              Container(width: 32, height: 32, alignment: Alignment.center, decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle), child: _t(bn(i + 1), c: _navy, w: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(child: _t(s)),
            ]),
          ),
        gap(14),
      ],
      if (_err.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(color: const Color(0x26FBBF24), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x66FCD34D))),
          child: _t(_err, c: dl(const Color(0xFF78350F), const Color(0xFFFFFBEB))),
        ),
      _t(again ? 'আগের টিভির কোড (টিভিতে একই কোড থাকলে শুধু যুক্ত করুন চাপুন)' : 'টিভির কোড', size: 14, a: .75),
      gap(4),
      TextField(
        controller: _code,
        autofocus: widget.code.isEmpty,
        keyboardType: TextInputType.number,
        maxLength: 6,
        inputFormatters: [_digits],
        textAlign: TextAlign.center,
        cursorColor: _navy,
        style: ts(34, w: 700, c: _navy).copyWith(letterSpacing: 12),
        decoration: _field('••••••', white: true),
        onSubmitted: (_) => _go(),
      ),
      gap(16),
      _t('আপনার নাম (টিভিতে দেখাবে, না দিলেও চলবে)', size: 14, a: .75),
      gap(4),
      TextField(controller: _name, maxLength: 40, cursorColor: _gold, style: ts(18, c: _ink), decoration: _field('যেমন: সুমন', white: false)),
      if (widget.from.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: _t('টিভিতে প্রথমে খুলবে: ${castLabel(widget.from)}', size: 14, c: _hint)),
      gap(20),
      FilledButton(
        onPressed: ready ? _go : null,
        style: FilledButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: _navy,
          disabledBackgroundColor: _gold.withValues(alpha: .5),
          disabledForegroundColor: _navy.withValues(alpha: .6),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: ts(20, w: 700),
        ),
        child: Text(_busy ? 'যুক্ত হচ্ছে…' : 'টিভির সাথে যুক্ত করুন'),
      ),
      gap(20),
      TextButton(
        onPressed: () => openLink(context, '/cast/screen'),
        child: _t('এখানে শুধু বাছাই করা পাতা টিভিতে যায়। পুরো অ্যাপ টিভিতে দেখাতে এখানে চাপুন।', size: 14, c: _hint, align: TextAlign.center),
      ),
      TextButton(
        onPressed: () => openLink(context, _code.text.length == 6 ? '/present?pair=${_code.text}' : '/present'),
        child: _t('হিসাবের স্লাইড দেখাতে চান? অনুমতিপ্রাপ্ত সদস্যরা প্রেজেন্টেশন পাতা থেকে একই কোডে যুক্ত হন।', size: 14, a: .6, align: TextAlign.center),
      ),
    ]);
  }
}

/// বাংলা কিবোর্ডের অঙ্কও চলে
final _digits = TextInputFormatter.withFunction((old, v) {
  final s = [for (final c in v.text.runes) c >= 0x9E6 && c <= 0x9EF ? '${c - 0x9E6}' : String.fromCharCode(c)].join().replaceAll(RegExp(r'\D'), '');
  return s == v.text ? v : TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
});

BoxDecoration _card(double r, {double a = .07, Color? c}) => BoxDecoration(color: c ?? _w(a), borderRadius: BorderRadius.circular(r), border: Border.all(color: _w(.1)));

class CastRemote extends StatefulWidget {
  const CastRemote({super.key, required this.link, this.from = '', required this.onGone});

  final CastLink link;
  final String from;
  final ValueChanged<String> onGone;

  @override
  State<CastRemote> createState() => _CastRemoteState();
}

class _CastRemoteState extends State<CastRemote> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _screen = MethodChannel('rbc/screen');
  J _tv = {'mode': 'web', 'path': '/', 'zoom': 1, 'auto': 0, 'black': false, 'tvOnline': true};
  bool _net = true, _sending = false, _over = false;
  String _err = '';
  double _pos = 0, _legacy = 0;
  DateTime _input = DateTime(2000), _sent = DateTime(2000);
  Timer? _poll, _flushT;
  final _custom = TextEditingController();
  late final AnimationController _fling;

  @override
  void initState() {
    super.initState();
    _fling = AnimationController.unbounded(vsync: this)..addListener(() => _setPos(_fling.value));
    WidgetsBinding.instance.addObserver(this);
    _keepOn(true);
    _tick();
  }

  @override
  void dispose() {
    _over = true;
    WidgetsBinding.instance.removeObserver(this);
    _keepOn(false);
    _poll?.cancel();
    _flushT?.cancel();
    _fling.dispose();
    _custom.dispose();
    super.dispose();
  }

  void _keepOn(bool on) => _screen.invokeMethod<void>('keepOn', on).catchError((_) {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _poll?.cancel();
    if (state == AppLifecycleState.resumed) _tick();
  }

  double get _max => math.max(0, numOf(_tv['tvH']).toDouble() - numOf(_tv['tvVh']).toDouble());
  double get _vh => numOf(_tv['tvVh']).toDouble();
  double get _zoom => truthy(_tv['zoom']) ? numOf(_tv['zoom']).toDouble() : 1;

  void _merge(J j) {
    if (_over) return;
    setState(() {
      _net = true;
      _tv = {..._tv, ...j};
      if (!_fling.isAnimating && DateTime.now().difference(_input).inMilliseconds > 1500 && j['tvPos'] != null) _pos = (numOf(j['tvPos']) / 1000).clamp(0, 1).toDouble();
    });
  }

  void _fail(CastError e) {
    if (_over) return;
    if (e.gone) {
      _over = true;
      return widget.onGone(e.status == 404 ? 'টিভির সংযোগ শেষ হয়েছে (টিভি বন্ধ বা নতুন কোড)। টিভির কোড দেখে আবার যুক্ত হন।' : e.message);
    }
    setState(() => e.offline ? _net = false : _err = e.message);
  }

  Future<void> _tick() async {
    _poll?.cancel();
    try {
      _merge(await CastApi.call('GET', widget.link.code, token: widget.link.token));
    } on CastError catch (e) {
      _fail(e);
    }
    _poll?.cancel();
    if (!_over) _poll = Timer(const Duration(seconds: 2), _tick);
  }

  Future<void> _send(J body, {bool quiet = false}) async {
    if (!quiet) HapticFeedback.lightImpact();
    try {
      final j = await CastApi.call('PUT', widget.link.code, token: widget.link.token, body: body);
      _err = '';
      _merge(j);
    } on CastError catch (e) {
      _fail(e);
    }
  }

  // ফোনে লক্ষ্য ঠিক হয়, সর্বশেষটাই টিভিতে যায় (মাঝেরগুলো বাদ)
  Future<void> _flush() async {
    _flushT?.cancel();
    if (_sending || _over) return;
    final wait = 90 - DateTime.now().difference(_sent).inMilliseconds;
    if (wait > 0) {
      _flushT = Timer(Duration(milliseconds: wait), _flush);
      return;
    }
    _sending = true;
    _sent = DateTime.now();
    final p = (_pos * 10000).round() / 10000;
    await _send({'scroll': p}, quiet: true);
    _sending = false;
    if ((_pos - p).abs() > .0001 && _net) _flush();
  }

  void _setPos(double p) {
    if (_over) return;
    if (_fling.isAnimating && (p <= 0 || p >= 1)) _fling.stop();
    setState(() => _pos = p.clamp(0, 1).toDouble());
    _input = DateTime.now();
    _flush();
  }

  void _jump(double p, String cmd) {
    _fling.stop();
    if (_max > 0) {
      HapticFeedback.lightImpact();
      _setPos(p);
    } else {
      _send({'cmd': {'t': cmd}});
    }
  }

  void _page(int d) {
    _fling.stop();
    if (_max <= 0) {
      _send({'cmd': {'t': 'page', 'd': d}});
      return;
    }
    HapticFeedback.lightImpact();
    _setPos(_pos + d * _vh * .85 / _max);
  }

  static const _padH = 224.0;
  double get _ratio => _max > 0 ? _vh / _padH * 1.15 / _max : 0;

  void _drag(double dy) {
    if (_max > 0) return _setPos(_pos - dy * _ratio);
    _legacy -= dy * 2.5;
    if (_legacy.abs() > 40) {
      _send({'cmd': {'t': 'by', 'dy': _legacy.round()}}, quiet: true);
      _legacy = 0;
    }
  }

  void _release(double v) {
    if (_max > 0 && v.abs() > 120) _fling.animateWith(FrictionSimulation(.02, _pos, -v * _ratio, tolerance: const Tolerance(distance: .0005, velocity: .01)));
  }

  void _open() {
    try {
      final p = castPath(_custom.text);
      _custom.clear();
      FocusScope.of(context).unfocus();
      _send({'path': p});
    } on CastError catch (e) {
      setState(() => _err = e.message);
    }
  }

  Future<void> _stop() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: dl(C.surface, _navy),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _t('টিভি থেকে বিচ্ছিন্ন করবেন?', size: 18, w: FontWeight.w700),
            _t('টিভি আবার কোডের পর্দায় ফিরবে। পরে একই কোড দিয়ে আবার যুক্ত হতে পারবেন।', size: 14, a: .7),
            const SizedBox(height: 20),
            Row(spacing: 8, children: [
              Expanded(child: _Key('না, থাক', () => Navigator.pop(c, false))),
              Expanded(child: _Key('হ্যাঁ, বিচ্ছিন্ন', () => Navigator.pop(c, true), bg: const Color(0xFFEF4444))),
            ]),
          ]),
        ),
      ),
    );
    if (ok != true || _over) return;
    _over = true;
    _poll?.cancel();
    try {
      await CastApi.call('DELETE', widget.link.code, token: widget.link.token);
    } on CastError catch (e) {
      debugPrint('cast: ${e.message}');
    }
    widget.onGone('');
  }

  @override
  Widget build(BuildContext context) {
    final slides = _tv['mode'] == 'slides', online = truthy(_tv['tvOnline']), at = truthy(_tv['tvAt']) ? str(_tv['tvAt']) : str(_tv['path']);
    final auto = numOf(_tv['auto']).toInt(), black = truthy(_tv['black']);
    const g = SizedBox(height: 12);
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 40 + MediaQuery.viewInsetsOf(context).bottom),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: _card(99, a: .1),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: !_net ? Colors.amber : online ? const Color(0xFF34D399) : const Color(0xFFF87171))),
                const SizedBox(width: 8),
                Flexible(child: _t('${!_net ? 'ইন্টারনেট নেই, আবার চেষ্টা চলছে…' : online ? 'টিভি যুক্ত' : 'টিভি সাড়া দিচ্ছে না'} · ${widget.link.code}', size: 14, max: 1)),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          _Key('বিচ্ছিন্ন', _stop, p: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), size: 14, w: FontWeight.w600, r: 12),
        ]),
        g,
        Container(
          padding: const EdgeInsets.all(4),
          decoration: _card(16, c: Colors.black.withValues(alpha: .25)),
          child: Row(spacing: 4, children: [
            Expanded(child: _Key('🌐 ওয়েবসাইট', () => slides ? _send({'path': castable(str(_tv['path'])) ? _tv['path'] : '/'}) : null, on: !slides, flat: true, w: FontWeight.w600, r: 12)),
            Expanded(child: _Key('📊 হিসাবের স্লাইড', () => openLink(context, '/present?tv=1'), on: slides, flat: true, w: FontWeight.w600, r: 12)),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.from.isNotEmpty && !slides)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _tap(
              () => _send({'path': widget.from}),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  const Text('📺', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_t('যে পাতা থেকে এলেন, সেটি টিভিতে দেখান', c: _navy, w: FontWeight.w700), _t(castLabel(widget.from), size: 14, c: _navy, max: 1)])),
                ]),
              ),
              _card(16, c: _gold),
            ),
          ),
        if (slides)
          Container(
            margin: const EdgeInsets.only(bottom: 20),
            padding: const EdgeInsets.all(20),
            decoration: _card(24, a: .08),
            child: Column(children: [
              _t('টিভিতে এখন হিসাবের স্লাইড চলছে', size: 18, w: FontWeight.w700, align: TextAlign.center),
              _t('স্লাইড চালাতে “হিসাবের স্লাইড” চাপুন, অথবা নিচের যেকোনো পাতা বেছে ওয়েবসাইটে ফিরুন।', size: 14, a: .65, align: TextAlign.center),
            ]),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _card(24, a: .08),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_t('টিভিতে এখন', size: 12, a: .6), _t(castLabel(at), size: 20, w: FontWeight.w700, max: 1)])),
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: _card(99, a: .1), child: _t('${bn((_pos * 100).round())}%', size: 14)),
            ]),
          ),
          g,
          SizedBox(
            height: _padH,
            child: Row(spacing: 8, children: [
              Expanded(
                child: Semantics(
                  label: 'টাচপ্যাড: আঙুল উপরে-নিচে টেনে টিভির পাতা সরান',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragDown: (_) => _fling.stop(),
                    onVerticalDragUpdate: (d) => _drag(d.delta.dy),
                    onVerticalDragEnd: (d) => _release(d.velocity.pixelsPerSecond.dy),
                    child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: _w(.15)), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_w(.14), _w(.04)])),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Container(
                          width: 32,
                          height: 56,
                          padding: const EdgeInsets.all(6),
                          alignment: Alignment.topCenter,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), border: Border.all(color: _w(.5), width: 2)),
                          child: Container(width: 6, height: 12, decoration: BoxDecoration(color: _w(.8), borderRadius: BorderRadius.circular(6))),
                        ),
                        const SizedBox(height: 8),
                        _t('আঙুল দিয়ে উপরে-নিচে টানুন', a: .85, align: TextAlign.center),
                        _t('ফোনে পড়ার মতোই টিভির পাতা সরবে', size: 12, a: .5, align: TextAlign.center),
                      ]),
                    ),
                  ),
                ),
              ),
              _bar(),
            ]),
          ),
          g,
          Row(spacing: 8, children: [
            Expanded(child: _Key('⤒ শুরু', () => _jump(0, 'top'), label: 'পাতার শুরুতে')),
            Expanded(child: _Key('▲ উপরে', () => _page(-1), label: 'এক পর্দা উপরে')),
            Expanded(child: _Key('▼ নিচে', () => _page(1), label: 'এক পর্দা নিচে')),
            Expanded(child: _Key('⤓ শেষ', () => _jump(1, 'end'), label: 'পাতার শেষে')),
          ]),
          g,
          Row(spacing: 8, children: [
            Expanded(child: _Key('◀ আগের পাতা', () => _send({'cmd': {'t': 'back'}}))),
            Expanded(child: _Key('⟳ নতুন করে', () => _send({'cmd': {'t': 'reload'}}))),
            Expanded(child: _Key('পরের পাতা ▶', () => _send({'cmd': {'t': 'forward'}}))),
          ]),
          g,
          Container(
            padding: const EdgeInsets.all(8),
            decoration: _card(16, a: .06),
            child: Row(spacing: 8, children: [
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: _t('লেখার মাপ', size: 14, a: .7)),
              Expanded(child: _Key('A−', () => _send({'zoom': _zoom - .1}), label: 'লেখা ছোট করুন')),
              SizedBox(width: 48, child: _t('${bn((_zoom * 100).round())}%', size: 14, align: TextAlign.center)),
              Expanded(child: _Key('A+', () => _send({'zoom': _zoom + .1}), label: 'লেখা বড় করুন')),
            ]),
          ),
          g,
          Container(
            padding: const EdgeInsets.all(8),
            decoration: _card(16, a: .06),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.fromLTRB(8, 0, 8, 6), child: _t('নিজে নিজে ধীরে স্ক্রল (অনুষ্ঠানে চালিয়ে রাখুন)', size: 14, a: .7)),
              Row(spacing: 8, children: [
                for (final (i, a) in const ['বন্ধ', 'ধীরে', 'মাঝারি', 'দ্রুত'].indexed)
                  Expanded(child: _Key(a, () => _send({'auto': i}), bg: auto == i ? _gold : null, fg: auto == i ? _navy : null, w: auto == i ? FontWeight.w700 : FontWeight.w400, r: 12)),
              ]),
            ]),
          ),
          g,
          _Key(black ? '☀ টিভিতে পাতা আবার দেখান' : '◼ টিভির পর্দা কিছুক্ষণ কালো রাখুন', () => _send({'black': !black}), on: black, bg: black ? null : Colors.black.withValues(alpha: .4), w: FontWeight.w600),
          const SizedBox(height: 20),
        ],
        if (_err.isNotEmpty || !_net)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: const Color(0x33EF4444), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0x66F87171))),
            child: _t(_net ? _err : 'ইন্টারনেট সংযোগ নেই। সংযোগ ফিরলে নিজে থেকেই চলবে।', c: const Color(0xFFFEE2E2)),
          ),
        _t('টিভিতে কোন পাতা খুলবেন', size: 18, w: FontWeight.w700),
        const SizedBox(height: 8),
        for (var i = 0; i < castPages.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(spacing: 10, children: [
              for (var k = i; k < i + 2; k++) Expanded(child: k < castPages.length ? _dest(castPages[k], !slides && at.split(RegExp('[?#]')).first == castPages[k].path) : const SizedBox()),
            ]),
          ),
        Row(spacing: 8, children: [
          Expanded(
            child: TextField(
              controller: _custom,
              keyboardType: TextInputType.url,
              cursorColor: _gold,
              style: ts(15, c: _ink),
              decoration: _field('ওয়েবসাইটের যেকোনো লিংক দিন', white: false),
              onSubmitted: (_) => _open(),
            ),
          ),
          _Key('খুলুন', _open, w: FontWeight.w600, p: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
        ]),
        const SizedBox(height: 20),
        _t('এই ফোনে সংযোগ মনে থাকে: অ্যাপ বন্ধ করে আবার খুললেও সরাসরি রিমোট আসবে।', size: 12, a: .5, align: TextAlign.center),
      ],
    );
  }

  Widget _dest(({String path, String label, String sub, String icon, int color}) p, bool on) => _tap(
        () => _send({'path': p.path}),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Container(width: 44, height: 44, alignment: Alignment.center, decoration: BoxDecoration(color: Color(p.color).withValues(alpha: on ? .13 : .33), borderRadius: BorderRadius.circular(12)), child: Text(p.icon, style: const TextStyle(fontSize: 20))),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_t(p.label, w: FontWeight.w700, max: 1, c: on ? _onPick : null), _t(p.sub, size: 12, max: 1, c: on ? _onPick.withValues(alpha: .7) : _w(.55))])),
          ]),
        ),
        _card(16, c: on ? _pick : null),
      );

  /// পাশের দণ্ড: যেখানে ছোঁবেন, টিভির পাতা সরাসরি সেখানে
  Widget _bar() {
    void at(double y) {
      _fling.stop();
      _setPos((y - 16) / (_padH - 32));
    }

    return Semantics(
      slider: true,
      label: 'দ্রুত যান: যেখানে ছোঁবেন টিভির পাতা সেখানে যাবে',
      value: '${bn((_pos * 100).round())}%',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => at(d.localPosition.dy),
        onVerticalDragUpdate: (d) => at(d.localPosition.dy),
        child: Container(
          width: 48,
          decoration: _card(24, a: .08),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 20, top: 16, bottom: 16, width: 6, child: Container(decoration: BoxDecoration(color: _w(.15), borderRadius: BorderRadius.circular(6)))),
            Positioned(
              left: 5,
              top: 16 + _pos * (_padH - 34) - 18,
              child: Container(width: 36, height: 36, decoration: BoxDecoration(color: _gold, shape: BoxShape.circle, boxShadow: [BoxShadow(color: _gold.withValues(alpha: .25), spreadRadius: 4)])),
            ),
          ]),
        ),
      ),
    );
  }
}

Widget _tap(VoidCallback f, Widget child, BoxDecoration d) => Material(
      type: MaterialType.transparency,
      child: Ink(decoration: d, child: InkWell(onTap: f, borderRadius: d.borderRadius! as BorderRadius, child: child)),
    );

/// রিমোটের বোতাম
class _Key extends StatelessWidget {
  const _Key(this.text, this.onTap, {this.label, this.on = false, this.flat = false, this.bg, this.fg, this.w = FontWeight.w500, this.r = 16, this.size = 15, this.p = const EdgeInsets.symmetric(horizontal: 4, vertical: 13)});

  final String text;
  final String? label;
  final VoidCallback onTap;
  final bool on, flat;
  final Color? bg, fg;
  final FontWeight w;
  final double r, size;
  final EdgeInsets p;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: _tap(
          onTap,
          Padding(padding: p, child: Center(widthFactor: 1, heightFactor: 1, child: FittedBox(fit: BoxFit.scaleDown, child: _t(text, size: size, w: w, max: 1, c: on ? _onPick : fg)))),
          flat && !on ? BoxDecoration(borderRadius: BorderRadius.circular(r)) : _card(r, a: .1, c: on ? _pick : bg),
        ),
      );
}
