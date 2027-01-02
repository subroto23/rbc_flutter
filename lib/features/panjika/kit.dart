import 'dart:math' as math;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/features/panjika/almanac.dart';
import 'package:rbc_flutter_professional/features/panjika/engine.dart';
import 'package:rbc_flutter_professional/features/panjika/icons.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart' show Tap;
import 'package:rbc_flutter_professional/ui/layout.dart';

export 'package:rbc_flutter_professional/features/panjika/almanac.dart';
export 'package:rbc_flutter_professional/features/panjika/engine.dart';
export 'package:rbc_flutter_professional/features/panjika/icons.dart';
export 'package:rbc_flutter_professional/ui/controls.dart' show Tap;
export 'package:rbc_flutter_professional/ui/layout.dart' hide T, TR, Ic, ts, sp, b;

/// পঞ্জিকার রং ও ছোট অংশগুলো (ওয়েবের public/panjika/style.css-এর মাপে)।
class P {
  P._();

  static const gold = Color(0xFFF5C451);

  /// লেখা ও আইকনের রং; জমিনের জন্য [fill], দুই মোডেই তার উপরে সাদা লেখা
  static Color get brand => dl(const Color(0xFF7F1D1D), const Color(0xFFF2A59D));
  static Color get fill => dl(const Color(0xFF7F1D1D), const Color(0xFF6B2026));

  static Color get bg => dl(const Color(0xFFFBFAF7), C.surface2);
  static Color get card => dl(Colors.white, C.surface);
  static Color get ink => dl(const Color(0xFF1C1917), C.ink);
  static Color get muted => dl(const Color(0xFF6F6964), C.muted);
  static Color get faint => dl(const Color(0xFFA8A29E), const Color(0xFF6E6C86));
  static Color get line => dl(const Color(0xFFCFC8C0), C.line);
  static Color get row => dl(const Color(0xFFF1ECE6), const Color(0xFF2A283C));
  static Color get soft => dl(const Color(0xFFF1EBE6), const Color(0xFF262437));
  static Color get tabInk => dl(const Color(0xFF6B625C), C.muted);
  static Color get meta => dl(const Color(0xFF7A716A), C.muted);
  static Color get rel => dl(const Color(0xFF8A7F75), C.muted);
  static Color get cream => lit(0xFFFDF6EE);
  static Color get creamInk => lit(0xFF4A2A12);
  static Color get good => dl(const Color(0xFF15803D), C.success);
  static Color get bad => dl(const Color(0xFFB42318), C.danger);

  static Color kind(String k) => switch (k) {
        'ekadashi' => good,
        'purnima' => lit(0xFFB7791F),
        'amavasya' => lit(0xFF57534E),
        'puja' => bad,
        'special' => lit(0xFF6D28D9),
        'marriage' => lit(0xFFC2410C),
        'muslim' => lit(0xFF0F766E),
        'divas' => lit(0xFF1D4ED8),
        _ => brand,
      };

  static const raised = [
    BoxShadow(color: Color(0x1A3C190F), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x143C190F), offset: Offset(0, 3), blurRadius: 10),
  ];
}

/// ওয়েবে এই ফন্টের একটাই ওজন, কোথাও মোটা করা হয় না; গুরুত্ব বোঝাতে রং ও মাপ।
TextStyle ks(double s, {double? lh, Color? c, TextDecoration? deco, double track = 0}) => TextStyle(
      fontFamily: 'Kalpurush',
      fontFamilyFallback: const ['Inter'],
      fontSize: s,
      height: (lh ?? s * 1.55) / s,
      leadingDistribution: TextLeadingDistribution.even,
      fontWeight: FontWeight.w400,
      color: c ?? P.ink,
      letterSpacing: track,
      decoration: deco ?? TextDecoration.none,
      decorationColor: c ?? P.ink,
    );

/// পঞ্জিকার লেখা। *তারার* ভেতরের অংশ [boldC] রঙে হয়।
class K extends StatelessWidget {
  const K(this.text, {super.key, this.s = 15.5, this.lh, this.c, this.max, this.align, this.deco, this.track = 0, this.boldC});

  final String text;
  final double s, track;
  final double? lh;
  final Color? c, boldC;
  final int? max;
  final TextAlign? align;
  final TextDecoration? deco;

  @override
  Widget build(BuildContext context) {
    final style = ks(s, lh: lh, c: c, deco: deco, track: track), strut = StrutStyle.fromTextStyle(style, forceStrutHeight: true);
    final over = max == null ? null : TextOverflow.ellipsis;
    if (boldC == null) return Text(text, style: style, strutStyle: strut, maxLines: max, overflow: over, textAlign: align);
    final parts = text.split('*');
    return Text.rich(
      TextSpan(style: style, children: [for (final (i, t) in parts.indexed) TextSpan(text: t, style: i.isOdd ? TextStyle(color: boldC) : null)]),
      strutStyle: strut,
      maxLines: max,
      overflow: over,
      textAlign: align,
    );
  }
}

/// সব পাতায় একই হিসাব ও পাতা বদলের উপায়
class Pan extends InheritedNotifier<Almanac> {
  const Pan({super.key, required Almanac almanac, required this.go, required this.pair, required super.child}) : super(notifier: almanac);

  final void Function(String tab) go;
  final Pair pair;

  static Almanac of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Pan>()!.notifier!;
  static Pan at(BuildContext context) => context.getInheritedWidgetOfExactType<Pan>()!;

  @override
  bool updateShouldNotify(Pan oldWidget) => super.updateShouldNotify(oldWidget) || oldWidget.go != go;
}

/// যোটকের বাছাই: জন্ম নক্ষত্রের পাতা থেকেও বসানো যায়
class Pair {
  int groom = 0, groomPada = 1, bride = 0, bridePada = 1;
  bool shown = false;

  void setGroom(int nak, int pada) {
    groom = nak;
    groomPada = pada;
  }

  void setBride(int nak, int pada) {
    bride = nak;
    bridePada = pada;
  }
}

Widget card(Widget child, {double r = 16, EdgeInsets? p, EdgeInsets? mg, Color? bd}) => box(child, bg: P.card, bd: bd ?? P.line, r: r, p: p, mg: mg, clip: true);

Widget sub(String text, {double s = 16, EdgeInsets? p}) => Padding(padding: p ?? po(l: 2, r: 2, t: 18, b: 10), child: K(text, s: s));

/// তথ্যের সারিগুলো (dl.kv)
Widget kv(List<Kv> rows, {bool first = true}) => vs([
      for (final (i, x) in rows.indexed)
        box(
          LayoutBuilder(
            builder: (_, c) => hs([
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * .55),
                child: x.kSub.isEmpty ? K(x.k, c: P.muted) : vs([K(x.k, c: P.muted), K(x.kSub, s: 13.5, c: P.muted)], x: left),
              ),
              ex(vs([
                if (x.tail.isEmpty) K(x.v, align: TextAlign.end) else K('*${x.v}*${x.tail}', boldC: P.ink, align: TextAlign.end),
                if (x.sub.isNotEmpty) K(x.sub, s: 13.5, c: P.muted, align: TextAlign.end),
              ])),
            ], gap: 14, x: top),
          ),
          border: first && i == 0 ? null : topLine(P.line),
          p: pd(16, 9),
        ),
    ]);

/// হলুদ সারি: পারণ ও বিবাহের লগ্ন
Widget kvGold(List<Kv> rows, {bool first = true}) => box(
      vs([
        for (final (i, x) in rows.indexed)
          box(
            hs([
              vs([K(x.k, s: 12.5, lh: 15.6, c: lit(0xFF92400E)), if (x.kSub.isNotEmpty) K(x.kSub, s: 13.5, lh: 16.9, c: P.muted)], x: left),
              ex(vs([
                K(x.v, s: 12.5, lh: 15.6, c: lit(0xFF3F3A36), align: TextAlign.end),
                if (x.sub.isNotEmpty) K(x.sub, s: 13.5, lh: 16.9, c: P.muted, align: TextAlign.end),
              ])),
            ], gap: 14, x: top),
            border: first && i == 0 ? null : topLine(P.line),
            p: pd(16, 9),
          ),
      ]),
      bg: lit(0xFFFFF6D8),
    );

/// ভরাট বোতাম
class Primary extends StatelessWidget {
  const Primary(this.text, {super.key, required this.onTap, this.h = 44, this.r = 10, this.s = 15.5, this.icon, this.soft = false, this.line = false, this.full = true, this.p = 20});

  final String text;
  final VoidCallback? onTap;
  final double h, r, s, p;
  final String? icon;

  /// সাদা বোতাম; [line] হলে লাল রেখা ও লেখা
  final bool soft, line, full;

  @override
  Widget build(BuildContext context) {
    final ink = line ? P.brand : soft ? P.ink : Colors.white;
    return Opacity(
      opacity: onTap == null ? .55 : 1,
      child: Tap(
        onTap: onTap,
        child: box(
          hs([
            if (icon != null) PIcon(icon!, size: 18, c: ink, stroke: 2),
            fx(K(text, s: s, c: ink, align: TextAlign.center)),
          ], gap: 8, m: MainAxisAlignment.center, min: !full),
          bg: soft || line ? P.card : P.fill,
          bd: line ? P.brand : soft ? P.line : null,
          r: r,
          h: h,
          p: pd(p),
        ),
      ),
    );
  }
}

Widget link(String text, VoidCallback onTap) => Tap(onTap: onTap, child: K(text, c: P.brand));

/// দুই-তিনটির মধ্যে একটি (.seg)
class Seg extends StatelessWidget {
  const Seg({super.key, required this.value, required this.options, required this.onChange, this.scroll = false});

  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChange;

  /// অনেকগুলো হলে পাশে সরানো যায়
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    Widget one((String, String) o, [double extra = 0]) => Tap(
          onTap: () => onChange(o.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            decoration: BoxDecoration(color: o.$1 == value ? P.card : Colors.transparent, borderRadius: BorderRadius.circular(9), boxShadow: o.$1 == value ? P.raised : null),
            child: Padding(padding: pd((scroll ? 12 : 8) + extra, 7), child: K(o.$2, s: 14.5, c: o.$1 == value ? P.brand : P.tabInk, align: TextAlign.center, max: 1)),
          ),
        );
    return box(
      scroll ? TabStrip(at: options.indexWhere((o) => o.$1 == value), children: (extra) => [for (final o in options) one(o, extra)]) : hs([for (final o in options) ex(one(o))], gap: 2),
      bg: P.soft,
      r: 12,
      p: pa(4),
      clip: true,
    );
  }
}

/// পাশে সরানো ট্যাব: বাছাই করাটি সব সময় চোখের সামনে থাকে
class TabStrip extends StatefulWidget {
  const TabStrip({super.key, required this.at, required this.children});

  final int at;
  /// [extra]: প্রতি পাশে বাড়তি ফাঁক
  final List<Widget> Function(double extra) children;

  @override
  State<TabStrip> createState() => _TabStripState();
}

class _TabStripState extends State<TabStrip> {
  double _max = 0, _extra = 0;
  final _keys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    _show(Duration.zero);
  }

  @override
  void didUpdateWidget(TabStrip old) {
    super.didUpdateWidget(old);
    if (old.at != widget.at) _show(const Duration(milliseconds: 220));
  }

  /// সব ধরে গেলে বাকি জায়গা সমান ভাগে (ওয়েবের flex: 1 0 auto)
  void _spread(double max) {
    if (max == _max) return;
    _max = max;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sum = _keys.fold<double>(0, (n, k) => n + (k.currentContext?.size?.width ?? 0)) - 2 * _extra * _keys.length;
      final extra = math.max(0.0, (max - sum - 2 * (_keys.length - 1)) / _keys.length / 2 - .01);
      if ((extra - _extra).abs() > .1) setState(() => _extra = extra);
    });
  }

  void _show(Duration d) => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = mounted && widget.at >= 0 ? _keys[widget.at].currentContext : null;
        if (c != null) Scrollable.ensureVisible(c, alignment: .5, duration: d);
      });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) {
          final list = widget.children(_extra);
          if (_keys.length != list.length) _max = 0;
          while (_keys.length < list.length) {
            _keys.add(GlobalKey());
          }
          if (_keys.length > list.length) _keys.length = list.length;
          _spread(c.maxWidth);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: hs([for (final (i, w) in list.indexed) KeyedSubtree(key: _keys[i], child: w)], gap: 2, min: true),
          );
        },
      );
}

/// উপ-বিভাগের সারি (.subbar)
class SubBar extends StatelessWidget {
  const SubBar({super.key, required this.value, required this.options, required this.onChange, this.trail});

  final String value;
  final List<(String, String)> options;
  final ValueChanged<String> onChange;
  final Widget? trail;

  @override
  Widget build(BuildContext context) => box(
        hs([
          ex(Padding(
            padding: pa(4),
            child: TabStrip(at: options.indexWhere((o) => o.$1 == value), children: (extra) => [
              for (final (k, n) in options)
                Tap(
                  onTap: () => onChange(k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(color: k == value ? P.card : Colors.transparent, borderRadius: BorderRadius.circular(10), boxShadow: k == value ? P.raised : null),
                    child: Padding(padding: pd(13 + extra, 8), child: K(n, s: 14, c: k == value ? P.brand : P.tabInk, track: .1, max: 1)),
                  ),
                ),
            ]),
          )),
          if (trail != null) trail!,
        ]),
        bg: P.soft,
        r: 14,
        mg: po(l: 12, r: 12, t: 10, b: 2),
        clip: true,
      );
}

/// ঘরের উপরে নাম
Widget labeled(String label, Widget child, {double s = 13.5}) => vs([K(label, s: s, c: P.muted), child], gap: 6);

Widget _frame(Widget child, {double r = 10}) => box(child, bg: P.card, bd: P.line, r: r, p: po(l: 14, t: 9, r: 12, b: 9));

/// নিচ থেকে খোলা বাছাই (select.js-এর মতো); বেশি হলে খোঁজার ঘর থাকে।
class Select<V> extends StatelessWidget {
  const Select({super.key, required this.value, required this.options, required this.onChange, required this.title, this.label, this.c});

  final V value;
  final List<(V, String)> options;
  final ValueChanged<V> onChange;
  final String title;

  /// তালিকায় নেই এমন মান দেখানোর জন্য
  final String? label;
  final Color? c;

  @override
  Widget build(BuildContext context) => Tap(
        label: title,
        onTap: () async {
          FocusManager.instance.primaryFocus?.unfocus();
          final v = await showModalBottomSheet<(V,)>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            barrierColor: const Color(0x6B140A08),
            builder: (_) => _Options<V>(title: title, value: value, options: options),
          );
          if (v != null && v.$1 != value) onChange(v.$1);
        },
        child: _frame(hs([
          ex(K(label ?? options.where((o) => o.$1 == value).firstOrNull?.$2 ?? '', c: c, max: 1)),
          PIcon('chev', size: 18, c: P.muted, stroke: 2),
        ], gap: 10)),
      );
}

class _Options<V> extends StatefulWidget {
  const _Options({required this.title, required this.value, required this.options});

  final String title;
  final V value;
  final List<(V, String)> options;

  @override
  State<_Options<V>> createState() => _OptionsState<V>();
}

class _OptionsState<V> extends State<_Options<V>> {
  String find = '';
  late final scroll = ScrollController(initialScrollOffset: (widget.options.indexWhere((o) => o.$1 == widget.value) * 48.8 - 150).clamp(0, widget.options.length * 48.8));

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context), rows = [for (final o in widget.options) if (o.$2.toLowerCase().contains(find.trim().toLowerCase())) o];
    return Padding(
      padding: po(b: media.viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: media.size.height * .72),
        decoration: BoxDecoration(color: P.card, borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
        child: Material(
          type: MaterialType.transparency,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            gapH(8),
            box(null, w: 40, h: 4, r: 2, bg: lit(0xFFDDD3CE)),
            Padding(padding: po(l: 16, r: 16, t: 8, b: 10), child: K(widget.title, s: 16.5, align: TextAlign.center)),
            box(null, h: 1, bg: P.line),
            if (widget.options.length > 12) Padding(padding: po(l: 12, r: 12, t: 10), child: Entry(value: '', hint: 'খুঁজুন…', onChanged: (v) => setState(() => find = v))),
            Flexible(
              child: ListView.builder(
                controller: scroll,
                shrinkWrap: true,
                padding: po(l: 8, r: 8, t: 6, b: 12 + media.padding.bottom),
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final on = rows[i].$1 == widget.value;
                  return Tap(
                    onTap: () => Navigator.pop(context, (rows[i].$1,)),
                    child: box(
                      hs([ex(K(rows[i].$2, s: 16, c: on ? P.brand : P.ink)), if (on) const PIcon('tick', size: 17, stroke: 2.2)], gap: 10),
                      bg: on ? lit(0xFFF7EFEC) : null,
                      r: 8,
                      p: pd(14, 12),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// লেখার ঘর
class Entry extends StatefulWidget {
  const Entry({super.key, required this.value, required this.onChanged, this.number = false, this.hint, this.onSubmit});

  final String value;
  final ValueChanged<String> onChanged;
  final bool number;
  final String? hint;
  final VoidCallback? onSubmit;

  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  late final ctl = TextEditingController(text: _show(widget.value));

  String _show(String v) => widget.number ? bnNum(v) : v;

  /// বাংলা বা ইংরেজি, যে সংখ্যাতেই লেখা হোক
  String _read(String v) => widget.number ? v.replaceAllMapped(RegExp('[০-৯]'), (m) => '${m[0]!.codeUnitAt(0) - 0x9E6}') : v;

  @override
  void didUpdateWidget(Entry old) {
    super.didUpdateWidget(old);
    if (_read(ctl.text) != widget.value) ctl.text = _show(widget.value);
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: ctl,
        onChanged: (v) => widget.onChanged(_read(v)),
        onSubmitted: (_) => widget.onSubmit?.call(),
        keyboardType: widget.number ? TextInputType.number : TextInputType.text,
        inputFormatters: [if (widget.number) FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')), if (widget.number) LengthLimitingTextInputFormatter(4)],
        style: ks(15.5),
        cursorColor: P.brand,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: P.card,
          hintText: widget.hint,
          hintStyle: ks(15.5, c: P.faint),
          contentPadding: pd(12, 10),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: P.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: P.brand)),
        ),
      );
}

Widget _pickerTheme(BuildContext context, Widget? child) => Localizations.override(
      context: context,
      locale: const Locale('bn'),
      delegates: GlobalMaterialLocalizations.delegates,
      child: Theme(
        data: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: P.fill, brightness: C.dark ? Brightness.dark : Brightness.light, primary: P.brand, onPrimary: dl(Colors.white, P.fill), surface: P.card, onSurface: P.ink, surfaceTint: Colors.transparent, surfaceContainerHigh: P.card),
          fontFamily: 'Kalpurush',
        ),
        child: child!,
      ),
    );

String dmy(DateTime d) => '${bnNum('${d.day}'.padLeft(2, '0'))}/${bnNum('${d.month}'.padLeft(2, '0'))}/${bnNum(d.year)}';

class DayField extends StatelessWidget {
  const DayField({super.key, required this.value, required this.onChanged, required this.first, required this.last});

  final DateTime? value;
  final DateTime first, last;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => Tap(
        label: 'তারিখ বাছাই',
        onTap: () async {
          FocusManager.instance.primaryFocus?.unfocus();
          final v = await showDatePicker(context: context, initialDate: value ?? last, firstDate: first, lastDate: last, builder: _pickerTheme);
          if (v != null) onChanged(DateTime.utc(v.year, v.month, v.day));
        },
        child: _frame(hs([ex(K(value == null ? 'দিন/মাস/বছর' : dmy(value!), c: value == null ? P.faint : P.ink, max: 1)), PIcon('cal', size: 18, c: P.ink)], gap: 8)),
      );
}

class ClockField extends StatelessWidget {
  const ClockField({super.key, required this.value, required this.onChanged});

  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) => Tap(
        label: 'সময় বাছাই',
        onTap: () async {
          final v = await showTimePicker(context: context, initialTime: value, builder: _pickerTheme);
          if (v != null) onChanged(v);
        },
        child: _frame(hs([
          ex(K('${bnNum('${value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod}'.padLeft(2, '0'))}:${bnNum('${value.minute}'.padLeft(2, '0'))} ${value.hour < 12 ? 'AM' : 'PM'}', max: 1)),
          PIcon('clock', size: 18, c: P.ink),
        ], gap: 8)),
      );
}

/// নিচ থেকে ওঠা পাতা (dialog#sheet)
Future<void> openPanel(BuildContext context, Widget Function(BuildContext) body, {double top = .92}) {
  final pan = Pan.at(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x8C140A08),
    builder: (sheet) => Pan(
      almanac: pan.notifier!,
      go: pan.go,
      pair: pan.pair,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * top),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: P.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
        child: Material(
          type: MaterialType.transparency,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: 54,
              child: Stack(alignment: Alignment.center, children: [
                box(null, w: 40, h: 5, r: 9, bg: lit(0xFFD6D3D1)),
                Positioned(
                  right: 12,
                  child: Tap(
                    label: 'বন্ধ করুন',
                    onTap: () => Navigator.pop(sheet),
                    child: box(Center(child: Icon(Icons.close, size: 18, color: P.muted)), w: 34, h: 34, r: 17, bg: lit(0xFFE7E5E4)),
                  ),
                ),
              ]),
            ),
            Flexible(child: SingleChildScrollView(padding: po(l: 12, r: 12, b: 18 + MediaQuery.paddingOf(sheet).bottom), child: Builder(builder: body))),
          ]),
        ),
      ),
    ),
  );
}
