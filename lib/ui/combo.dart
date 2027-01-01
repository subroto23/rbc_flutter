import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/controls.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';
import 'package:rbc_flutter_professional/ui/sheet.dart';

class Opt {
  const Opt(this.label, {String? value, this.hint = '', this.group, this.data}) : value = value ?? label;

  final String label, value, hint;
  final String? group;
  final Object? data;
}

/// খুঁজে বাছাই করার ঘর (ওয়েবের Combo): লিখলে তালিকা ছোট হয়; [free] হলে তালিকার বাইরের লেখাও রাখা যায়।
class Combo extends StatefulWidget {
  const Combo({
    super.key,
    required this.value,
    required this.onChange,
    required this.options,
    this.hint = 'খুঁজুন বা লিখুন',
    this.free = true,
    this.live = false,
    this.empty = 'মিলছে না',
    this.max = 60,
    this.p,
    this.r = 12,
    this.style,
    this.minMenu = 0,
    this.enabled = true,
  });

  final String value;
  final void Function(String text, Opt? option) onChange;
  final List<Opt> options;
  final String hint, empty;
  final bool free, live, enabled;
  final int max;
  final EdgeInsets? p;
  final double r, minMenu;
  final TextStyle? style;

  @override
  State<Combo> createState() => _ComboState();
}

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

class _ComboState extends State<Combo> {
  final _portal = OverlayPortalController();
  final _focus = FocusNode();
  final _group = Object();
  late String _text = widget.value;
  bool _typed = false;
  bool _open = false;
  Rect? _at;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focused);
  }

  void _focused() {
    if (_focus.hasFocus) {
      _show();
    } else if (_open) {
      _finish();
    }
  }

  @override
  void didUpdateWidget(Combo old) {
    super.didUpdateWidget(old);
    if (!_open) _text = widget.value;
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_focused)
      ..dispose();
    super.dispose();
  }

  void _show() {
    if (_open || !widget.enabled) return;
    setState(() => _open = true);
    _portal.show();
    SchedulerBinding.instance.addPostFrameCallback(_follow);
  }

  /// ঘর নড়লে (স্ক্রল, কিবোর্ড) তালিকাও সাথে সরে।
  void _follow(Duration _) {
    if (!mounted || !_open) return;
    final render = context.findRenderObject() as RenderBox?;
    if (render != null && render.attached && render.hasSize) {
      final rect = render.localToGlobal(Offset.zero) & render.size;
      if (rect != _at) setState(() => _at = rect);
    }
    SchedulerBinding.instance.addPostFrameCallback(_follow);
  }

  void _hide() {
    _portal.hide();
    setState(() {
      _open = false;
      _typed = false;
      _at = null;
    });
    _focus.unfocus();
  }

  List<Opt> get _shown {
    final q = _typed ? _norm(_text) : '';
    if (q.isEmpty) return widget.options.take(widget.max).toList();
    final words = q.split(' ');
    final hit = [
      for (final o in widget.options)
        if (words.every(_norm('${o.label} ${o.hint} ${o.group ?? ''}').contains)) o,
    ];
    final first = hit.where((o) => _norm(o.label).startsWith(q));
    return [...first, ...hit.where((o) => !_norm(o.label).startsWith(q))].take(widget.max).toList();
  }

  void _pick(Opt o) {
    _text = o.label;
    _hide();
    widget.onChange(o.label, o);
  }

  void _finish() {
    final typed = _typed, text = _text;
    final exact = _shown.where((o) => _norm(o.label) == _norm(text)).firstOrNull;
    if (!typed) _text = widget.value;
    _hide();
    if (!typed) return;
    if (exact != null) {
      _text = exact.label;
      widget.onChange(exact.label, exact);
    } else if (widget.free) {
      _text = text.trim();
      widget.onChange(_text, null);
    } else {
      setState(() => _text = widget.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackLayer(
      open: _open,
      onBack: _finish,
      child: TapRegion(
        groupId: _group,
        onTapOutside: (_) {
          if (_open) _finish();
        },
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (_) => _menu(context),
          child: Input(
            value: _text,
            focus: _focus,
            hint: widget.hint,
            enabled: widget.enabled,
            r: widget.r,
            p: (widget.p ?? pd(16, 12)).copyWith(right: 0),
            style: widget.style,
            onTap: _show,
            onSubmit: (_) {
              final shown = _shown;
              _typed && _text.trim().isNotEmpty && shown.isNotEmpty && !widget.live ? _pick(shown.first) : _finish();
            },
            onChanged: (v) {
              setState(() {
                _text = v;
                _typed = true;
              });
              _show();
              if (widget.live && widget.free) widget.onChange(v, null);
            },
            trail: Tap(
              onTap: !widget.enabled ? null : () => _open ? _finish() : _focus.requestFocus(),
              label: 'তালিকা দেখুন',
              child: SizedBox(width: 34, height: 40, child: Center(child: Ic('chevron', size: 14, c: C.muted))),
            ),
          ),
        ),
      ),
    );
  }

  Widget _menu(BuildContext context) {
    final r = _at;
    if (r == null) return const SizedBox.shrink();
    final media = MediaQuery.of(context);
    final vh = media.size.height - math.max(media.viewInsets.bottom, media.padding.bottom);
    final below = vh - r.bottom - 8;
    final up = below < 200 && r.top > below;
    final width = math.min(math.max(r.width, widget.minMenu), media.size.width - 16);
    final dx = math.max(8.0, math.min(r.left, media.size.width - width - 8));
    final maxHeight = math.max(140.0, math.min(256.0, (up ? r.top - 8 : below) - 4));
    final shown = _shown;
    final text = _text.trim();
    final canAdd = widget.free && _typed && text.isNotEmpty && !shown.any((o) => _norm(o.label) == _norm(text));
    String? last;
    final rows = <Widget>[];
    for (final o in shown) {
      if (o.group != null && o.group != last) {
        last = o.group;
        rows.add(Padding(padding: po(l: 12, r: 12, t: 8, b: 4), child: T(o.group!, s: 11, lh: 18, w: 600, c: C.muted, track: .3)));
      }
      rows.add(Tap(
        onTap: () => _pick(o),
        child: box(
          hs([ex(T(o.label, s: 14, max: 1)), if (o.hint.isNotEmpty) T(o.hint, s: 12, c: C.muted)], gap: 8, x: base),
          bg: _typed && o == shown.first ? C.lineA(.6) : null,
          p: pd(12, 8),
        ),
      ));
    }
    if (canAdd) {
      rows.add(Tap(onTap: _finish, child: box(TR([sp('নতুন হিসেবে রাখুন: '), b('“$text”')], s: 14), border: topLine(), bg: shown.isEmpty ? C.lineA(.6) : null, p: pd(12, 8))));
    }
    if (rows.isEmpty) rows.add(Padding(padding: pa(12), child: T(widget.empty, s: 14, c: C.muted)));
    return Positioned(
      left: dx,
      width: width,
      top: up ? null : r.bottom + 4,
      bottom: up ? media.size.height - r.top + 4 : null,
      child: TapRegion(groupId: _group, child: Material(
        color: C.surface,
        elevation: 8,
        shadowColor: const Color(0x66000000),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: C.line)),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: ListView(shrinkWrap: true, padding: pd(0, 4), children: rows),
        ),
      )),
    );
  }
}

/// সাধারণ বাছাই-ঘর (<select>-এর বদলে): মান আলাদা, নাম আলাদা।
class Pick extends StatelessWidget {
  const Pick({super.key, required this.value, required this.onChange, required this.options, this.hint = 'বাছাই করুন', this.free = false, this.p, this.r = 12, this.style, this.minMenu = 0});

  final String value;
  final ValueChanged<String> onChange;
  final List<Opt> options;
  final String hint;
  final bool free;
  final EdgeInsets? p;
  final double r, minMenu;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final cur = options.where((o) => o.value == value).firstOrNull;
    return Combo(
      value: cur?.label ?? (free ? value : ''),
      options: options,
      free: free,
      hint: hint,
      max: 500,
      p: p,
      r: r,
      style: style,
      minMenu: minMenu,
      onChange: (text, o) {
        if (o != null) {
          onChange(o.value);
        } else if (free) {
          onChange(text);
        }
      },
    );
  }
}

List<Opt> opts(Iterable<String> names) => [for (final n in names) Opt(n)];
