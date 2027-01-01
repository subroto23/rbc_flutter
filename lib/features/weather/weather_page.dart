import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/features/weather/weather_data.dart';

String _deg(double? v) => v == null ? '–' : '${bn(v.round())}°';
String _pct(double? v) => v == null ? '–' : '${bn(v.round())}%';
String _clock(int h, [int m = 0]) {
  final part = h < 5 ? 'রাত' : h < 12 ? 'সকাল' : h < 16 ? 'দুপুর' : h < 18 ? 'বিকাল' : h < 20 ? 'সন্ধ্যা' : 'রাত';
  return '$part ${bnDigits(h % 12 == 0 ? 12 : h % 12)}${m > 0 ? ':${bnDigits('$m'.padLeft(2, '0'))}' : 'টা'}';
}

String _hm(String? s) => s != null && RegExp(r'^\d{2}:\d{2}').hasMatch(s) ? _clock(int.parse(s.substring(0, 2)), int.parse(s.substring(3, 5))) : '–';
const _blue = Color(0xFF2563EB);

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static (WxPlace, Weather)? _last;
  WxPlace _place = _last?.$1 ?? homePlace;
  Weather? _w = _last?.$2;
  bool _busy = true, _pick = false;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    WeatherApi.saved().then((p) {
      if (mounted) _load(p);
    });
  }

  Future<void> _load(WxPlace p) async {
    final run = ++_run;
    setState(() {
      if (!samePlace(p, _place) && _w != null && _last?.$1 != p) _w = null;
      _place = p;
      _busy = true;
    });
    Weather? w;
    try {
      w = await WeatherApi.get(p);
      _last = (p, w);
    } catch (e) {
      debugPrint('weather: $e');
    }
    if (!mounted || run != _run) return;
    setState(() {
      _w = w ?? _w;
      _busy = false;
    });
  }

  void _choose(WxPlace p) {
    WeatherApi.save(p);
    setState(() => _pick = false);
    _load(p);
  }

  @override
  Widget build(BuildContext context) {
    final w = _w;
    return WebScreen(title: 'আবহাওয়া', subtitle: _place.name, onRefresh: () => _load(_place), children: [
      pageTitle('আবহাওয়া'),
      gapH(24),
      hs([
        Ic('pin', c: C.brand),
        ex(T(_place.name, w: 600)),
        Tap(onTap: () => setState(() => _pick = !_pick), child: chip('জায়গা বদলান', 'brand', 'edit')),
      ], gap: 8),
      if (_pick) Padding(padding: po(t: 12), child: PlacePicker(place: _place, onPick: _choose, onClose: () => setState(() => _pick = false))),
      gapH(24),
      if (w == null && _busy)
        panel(T('আবহাওয়ার তথ্য আনা হচ্ছে…', c: C.muted, align: TextAlign.center), p: pd(20, 64))
      else if (w == null)
        panel(
          vs([
            const T('এই মুহূর্তে আবহাওয়ার তথ্য পাওয়া যাচ্ছে না', w: 600, align: TextAlign.center),
            gapH(4),
            T('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।', s: 14, c: C.muted, align: TextAlign.center),
            gapH(16),
            Center(child: Btn('আবার চেষ্টা করুন', s: 14, p: pd(20, 10), onTap: () => _load(_place))),
          ]),
          p: pd(20, 56),
        )
      else
        AnimatedOpacity(opacity: _busy ? .5 : 1, duration: const Duration(milliseconds: 200), child: WeatherBody(w)),
    ]);
  }
}

class WeatherBody extends StatelessWidget {
  const WeatherBody(this.w, {super.key});

  final Weather w;

  @override
  Widget build(BuildContext context) {
    final today = w.days.firstOrNull;
    final (label, kind) = describe(w.code);
    final lows = [for (final d in w.days) if (d.min != null) d.min!], highs = [for (final d in w.days) if (d.max != null) d.max!];
    final lo = lows.isEmpty ? 0.0 : lows.reduce((a, b) => a < b ? a : b), hi = highs.isEmpty ? 1.0 : highs.reduce((a, b) => a > b ? a : b), span = hi > lo ? hi - lo : 1.0;
    return vs([
      panel(vs([
        hs([
          box(Center(child: WIcon(kind, day: w.day, size: 64)), w: 96, h: 96, r: 24, bg: C.brandA(.08)),
          ex(vs([T(_deg(w.temp), s: 60, lh: 60, w: 700), gapH(6), T(label, s: 18, w: 600, c: C.brand)])),
        ], gap: 16),
        gapH(16),
        wr([chip('সর্বোচ্চ ${_deg(today?.max)}', 'accent'), chip('সর্বনিম্ন ${_deg(today?.min)}'), chip('অনুভূত ${_deg(w.feels)}', 'muted')], gap: 8),
        gapH(16),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(color: C.accent.withValues(alpha: .07), border: Border(left: BorderSide(color: C.accent, width: 4))),
            padding: pd(16, 12),
            child: T(weatherTip(w), s: 14, lh: 22.75),
          ),
        ),
        gapH(24),
        grid([
          for (final (k, v) in [
            ('আর্দ্রতা', _pct(w.humidity)),
            ('বাতাস', w.wind == null ? '–' : '${bn(w.wind!.round())} কিমি/ঘণ্টা'),
            ('বৃষ্টির সম্ভাবনা', _pct(today?.rain)),
            ('ইউভি সূচক', today?.uv == null ? '–' : bn(today!.uv!.round())),
            ('সূর্যোদয়', _hm(today?.sunrise)),
            ('সূর্যাস্ত', _hm(today?.sunset)),
          ])
            box(vs([T(k, s: 12, c: C.muted, align: TextAlign.center), gapH(4), T(v, w: 700, c: C.brand, align: TextAlign.center)]), bg: C.brandA(.06), r: 16, p: pa(12)),
        ], gap: 12),
      ])),
      if (w.hours.isNotEmpty)
        panel(vs([
          const T('আগামী ১২ ঘণ্টা', s: 20, lh: 27.5, w: 700),
          gapH(16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: hs([
              for (final h in w.hours)
                box(
                  Column(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                    T(_clock(h.hour), s: 12, c: C.muted),
                    WIcon(describe(h.code).$2, day: h.day),
                    T(_deg(h.temp), w: 700),
                    T((h.rain ?? 0) >= 20 ? _pct(h.rain) : '', s: 11, w: 600, c: _blue),
                  ]),
                  w: 78,
                  bd: C.line,
                  r: 16,
                  p: pd(8, 12),
                ),
            ], gap: 12, min: true),
          ),
        ])),
      if (w.days.isNotEmpty)
        panel(vs([
          const T('৭ দিনের পূর্বাভাস', s: 20, lh: 27.5, w: 700),
          gapH(8),
          divided([
            for (final (i, d) in w.days.indexed)
              Padding(
                padding: pd(0, 12),
                child: hs([
                  SizedBox(width: 78, child: T(i == 0 ? 'আজ' : dateBn(d.date, Df.wdm).split(' ').first, w: 600, max: 1)),
                  SizedBox(width: 28, child: Align(alignment: Alignment.centerLeft, child: WIcon(describe(d.code).$2))),
                  SizedBox(width: 34, child: T((d.rain ?? 0) >= 20 ? _pct(d.rain) : '', s: 12, w: 600, c: _blue)),
                  ex(hs([
                    SizedBox(width: 28, child: T(_deg(d.min), s: 14, c: C.muted, align: TextAlign.right)),
                    ex(ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        height: 6,
                        color: C.ink.withValues(alpha: .08),
                        child: LayoutBuilder(builder: (_, c) {
                          final a = ((d.min ?? lo) - lo) / span, e = ((d.max ?? hi) - lo) / span;
                          return Padding(
                            padding: po(l: c.maxWidth * a.clamp(0, 1), r: c.maxWidth * (1 - e.clamp(0, 1))),
                            child: box(null, r: 9, grad: LinearGradient(colors: [C.brand, C.accent])),
                          );
                        }),
                      ),
                    )),
                    SizedBox(width: 28, child: T(_deg(d.max), s: 14, w: 700)),
                  ], gap: 6)),
                ], gap: 6),
              ),
          ]),
        ])),
      T('তথ্যসূত্র: Open-Meteo', s: 12, c: C.muted, align: TextAlign.right),
    ], gap: 24);
  }
}

/// জায়গা বদলানো: খোঁজা, তালিকা, GPS (বোতামে চাপ দিলে তবেই অনুমতি চায়)
class PlacePicker extends StatefulWidget {
  const PlacePicker({super.key, required this.place, required this.onPick, required this.onClose});

  final WxPlace place;
  final ValueChanged<WxPlace> onPick;
  final VoidCallback onClose;

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  String _q = '', _msg = '';
  List<WxPlace> _found = const [];
  bool _busy = false;
  Timer? _wait;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _type(String v) {
    setState(() => _q = v);
    _wait?.cancel();
    if (v.trim().length < 2) return setState(() => _found = const []);
    _wait = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _busy = true);
      var list = const <WxPlace>[], msg = '';
      try {
        list = await WeatherApi.search(v);
        if (list.isEmpty) msg = 'কোনো জায়গা পাওয়া যায়নি, অন্য নামে খুঁজুন।';
      } catch (_) {
        msg = 'খোঁজা গেল না। ইন্টারনেট সংযোগ দেখুন।';
      }
      if (!mounted || _q != v) return;
      setState(() {
        _found = list;
        _msg = msg;
        _busy = false;
      });
    });
  }

  Future<void> _gps() async {
    void say(String m) {
      if (mounted) setState(() => _msg = m);
    }

    say('আপনার অবস্থান খোঁজা হচ্ছে…');
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return say('ফোনের লোকেশন বন্ধ আছে। চালু করে আবার চাপুন, অথবা নাম লিখে খুঁজুন।');
      var ok = await Geolocator.checkPermission();
      if (ok == LocationPermission.denied) ok = await Geolocator.requestPermission();
      if (ok == LocationPermission.denied || ok == LocationPermission.deniedForever) return say('লোকেশনের অনুমতি পাওয়া যায়নি। নাম লিখে খুঁজুন বা তালিকা থেকে বেছে নিন।');
      final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 12)));
      double three(double v) => (v * 1000).round() / 1000;
      if (mounted) widget.onPick((name: 'আমার অবস্থান', lat: three(p.latitude), lon: three(p.longitude)));
    } catch (_) {
      say('অবস্থান পাওয়া যায়নি। নাম লিখে খুঁজুন বা তালিকা থেকে বেছে নিন।');
    }
  }

  @override
  Widget build(BuildContext context) => panel(vs([
        hs([const Expanded(child: T('জায়গা বদলান', w: 600)), IconBtn(icon: 'close', iconSize: 16, size: 32, label: 'বন্ধ করুন', onTap: widget.onClose)]),
        Input(value: _q, hint: 'গ্রাম, উপজেলা বা শহরের নাম লিখুন', lead: Padding(padding: po(l: 12), child: Ic('search', size: 16, c: C.muted)), p: pd(8, 11), onChanged: _type),
        if (_busy) T('খোঁজা হচ্ছে…', s: 14, c: C.muted),
        if (_found.isNotEmpty)
          box(
            divided([for (final p in _found) Tap(onTap: () => widget.onPick(p), child: Padding(padding: pd(12, 10), child: hs([Ic('pin', size: 15, c: C.brand), ex(T(p.name))], gap: 8)))]),
            bd: C.line,
            r: 12,
            clip: true,
          ),
        wr([for (final p in wxPlaces) Tap(onTap: () => widget.onPick(p), child: chip(p.name, samePlace(p, widget.place) ? 'brand' : 'muted'))], gap: 8),
        box(
          wr([
            Btn('আমার অবস্থান ব্যবহার করুন', icon: 'pin', iconSize: 15, s: 14, p: pd(16, 10), onTap: _gps),
            if (!samePlace(widget.place, homePlace)) Btn.ghost('কাদিরদীতে ফিরুন', s: 14, p: pd(16, 10), onTap: () => widget.onPick(homePlace)),
          ], gap: 8),
          border: topLine(),
          p: po(t: 16),
        ),
        if (_msg.isNotEmpty) T(_msg, s: 14, c: C.muted),
      ], gap: 16));
}

/// আবহাওয়ার আইকন
class WIcon extends StatelessWidget {
  const WIcon(this.kind, {super.key, this.day = true, this.size = 28});

  final String kind;
  final bool day;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _WPainter(kind, day, C.brand, C.muted));
}

final _rays = parseSvgPathData('M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6l1.4 1.4M17 17l1.4 1.4M5.6 18.4 7 17M17 7l1.4-1.4');
final _moonP = parseSvgPathData('M17 14.5A6.5 6.5 0 0 1 9.5 7a6.5 6.5 0 1 0 7.5 7.5z');
final _cloudP = parseSvgPathData('M7 18h10a4 4 0 0 0 .4-8 5.5 5.5 0 0 0-10.6 1.6A3.2 3.2 0 0 0 7 18z');
final _rainP = parseSvgPathData('M9 18l-1 3M13 18l-1 3M17 18l-1 3');
final _boltP = parseSvgPathData('M12.5 16 10 20h3l-1.5 3.5');
final _fogP = parseSvgPathData('M5 20h14M7 22.5h10');

class _WPainter extends CustomPainter {
  _WPainter(this.kind, this.day, this.brand, this.muted);

  final String kind;
  final bool day;
  final Color brand, muted;

  static const _gold = Color(0xFFF2B134);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void sun() {
      if (!day) return canvas.drawPath(_moonP, Paint()..color = brand);
      canvas
        ..drawCircle(const Offset(12, 12), 4.2, Paint()..color = _gold)
        ..drawPath(_rays, line(_gold, 1.8));
    }

    void cloud(double dx, double dy, double a) => canvas.drawPath(_cloudP.shift(Offset(dx, dy)), Paint()..color = muted.withValues(alpha: a));
    switch (kind) {
      case 'clear':
        sun();
      case 'partly':
        canvas
          ..save()
          ..translate(-3, -3)
          ..scale(.85);
        sun();
        canvas.restore();
        cloud(1, 1.5, .55);
      case 'rain' || 'storm':
        cloud(0, -3, .75);
        kind == 'rain' ? canvas.drawPath(_rainP, line(const Color(0xFF3B82F6), 1.8)) : canvas.drawPath(_boltP, line(_gold, 1.8));
      default:
        cloud(0, -1, .6);
        if (kind == 'fog') canvas.drawPath(_fogP, line(muted.withValues(alpha: .6), 1.6));
    }
  }

  @override
  bool shouldRepaint(_WPainter old) => old.kind != kind || old.day != day || old.brand != brand;
}
