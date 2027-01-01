import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';
import 'package:rbc_flutter_professional/ui/layout.dart';

/// চাপ দেওয়ার যেকোনো জায়গা।
class Tap extends StatefulWidget {
  const Tap({super.key, required this.onTap, required this.child, this.label, this.onLongPress});

  final VoidCallback? onTap, onLongPress;
  final Widget child;
  final String? label;

  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.onTap != null,
        label: widget.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          onTapDown: widget.onTap == null ? null : (_) => _set(true),
          onTapUp: (_) => _set(false),
          onTapCancel: () => _set(false),
          child: AnimatedOpacity(opacity: _down ? .6 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
        ),
      );
}

/// btn-icon
class IconBtn extends StatelessWidget {
  const IconBtn({super.key, required this.onTap, this.icon, this.child, this.label, this.size = 36, this.iconSize = 18, this.c});

  final VoidCallback? onTap;
  final String? icon, label;
  final Widget? child;
  final double size, iconSize;
  final Color? c;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        label: label,
        child: SizedBox.square(dimension: size, child: Center(child: child ?? Ic(icon!, size: iconSize, c: c ?? C.muted))),
      );
}

/// btn-rbc (ভরাট), btn-soft (হালকা), btn-ghost-rbc (ফ্রেম)
class Btn extends StatelessWidget {
  const Btn(this.text, {super.key, required this.onTap, this.busy = false, this.icon, this.iconSize = 17, this.p, this.r, this.s, this.full = false, this.bg, this.c, this.bd, this.lead}) : kind = 0;
  const Btn.soft(this.text, {super.key, required this.onTap, this.busy = false, this.icon, this.iconSize = 17, this.p, this.r, this.s, this.full = false, this.bg, this.c, this.bd, this.lead}) : kind = 1;
  const Btn.ghost(this.text, {super.key, required this.onTap, this.busy = false, this.icon, this.iconSize = 17, this.p, this.r, this.s, this.full = false, this.bg, this.c, this.bd, this.lead}) : kind = 2;

  final int kind;
  final String text;
  final VoidCallback? onTap;
  final bool busy, full;
  final String? icon;
  final double iconSize;
  final EdgeInsets? p;
  final double? r, s;
  final Color? bg, c, bd;
  final Widget? lead;

  @override
  Widget build(BuildContext context) {
    final color = c ?? (kind == 0 ? (C.dark ? const Color(0xFF0F0E1D) : Colors.white) : kind == 1 ? C.brand : C.ink);
    final size = s ?? (kind == 0 ? 15.2 : 14);
    final off = busy || onTap == null;
    return Opacity(
      opacity: off ? .6 : 1,
      child: Tap(
        onTap: off ? null : onTap,
        child: box(
          hs([
            if (lead != null) lead!,
            if (icon != null) Ic(icon!, size: iconSize, c: color),
            if (text.isNotEmpty) fx(T(text, s: size, lh: kind == 0 ? size * 1.25 : (size == 14 ? 20 : size * 1.43), w: 600, c: color, align: TextAlign.center)),
          ], gap: 8, m: MainAxisAlignment.center, min: !full),
          bg: bg ?? (kind == 0 ? C.brand : kind == 1 ? C.brandA(.1) : null),
          bd: bd ?? (kind == 2 ? C.line : null),
          r: r ?? 12,
          p: p ?? (kind == 0 ? pd(24, 10.1) : pd(16, 10)),
          shadow: kind == 0 && bg == null ? [BoxShadow(color: C.brandA(.35), offset: const Offset(0, 8), blurRadius: 16, spreadRadius: -10)] : null,
        ),
      ),
    );
  }
}

/// field-label; লেবেলের লাইন body-র উচ্চতা নেয়
class Lbl extends StatelessWidget {
  const Lbl(this.text, {super.key, this.opt});

  final String text;
  final String? opt;

  @override
  Widget build(BuildContext context) => TR([sp(text), if (opt != null) sp(' $opt', w: 400, c: C.muted)], s: 14, lh: 28.9, w: 600, c: C.ink.withValues(alpha: .85));
}

/// লেবেলসহ ঘর
Widget field(String label, Widget child, {String? opt, String? hint}) => vs([Lbl(label, opt: opt), child, if (hint != null) Hint(hint)]);

class Hint extends StatelessWidget {
  const Hint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => T(text, s: 12, lh: text.length > 48 ? 20 : 28.9, c: C.muted);
}

/// input-rbc: মান বাইরে থাকে (React-এর controlled input-এর মতো)
class Input extends StatefulWidget {
  const Input({
    super.key,
    required this.value,
    required this.onChanged,
    this.hint,
    this.lines = 1,
    this.number = false,
    this.phone = false,
    this.autofocus = false,
    this.p,
    this.r = 12,
    this.style,
    this.bg,
    this.bare = false,
    this.enabled = true,
    this.allow,
    this.onSubmit,
    this.lead,
    this.focus,
    this.onTap,
    this.obscure = false,
    this.maxLength,
    this.align = TextAlign.start,
    this.bd,
    this.trail,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int lines;
  final bool number, phone, autofocus, bare, enabled, obscure;
  final EdgeInsets? p;
  final double r;
  final TextStyle? style;
  final Color? bg, bd;
  final RegExp? allow;
  final ValueChanged<String>? onSubmit;
  final Widget? lead, trail;
  final FocusNode? focus;
  final VoidCallback? onTap;
  final int? maxLength;
  final TextAlign align;

  @override
  State<Input> createState() => _InputState();
}

class _InputState extends State<Input> {
  late final _text = TextEditingController(text: widget.value);
  FocusNode? _own;
  FocusNode get _focus => widget.focus ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_redraw);
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(Input old) {
    super.didUpdateWidget(old);
    if (widget.value != _text.text) {
      // বাংলা কিবোর্ডের অসমাপ্ত লেখা চলার সময় একই মান আবার বসানো হয় না
      _text.value = TextEditingValue(text: widget.value, selection: TextSelection.collapsed(offset: widget.value.length));
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_redraw);
    _own?.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? ts(16);
    final on = _focus.hasFocus && !widget.bare;
    final field = TextField(
      controller: _text,
      focusNode: _focus,
      autofocus: widget.autofocus,
      enabled: widget.enabled,
      obscureText: widget.obscure,
      maxLength: widget.maxLength,
      textAlign: widget.align,
      minLines: widget.obscure ? null : widget.lines,
      maxLines: widget.obscure || widget.lines == 1 ? 1 : widget.lines + 5,
      keyboardType: widget.phone
          ? TextInputType.phone
          : widget.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : widget.lines > 1
                  ? TextInputType.multiline
                  : TextInputType.text,
      inputFormatters: widget.allow == null ? null : [FilteringTextInputFormatter.allow(widget.allow!)],
      style: style,
      cursorColor: C.brand,
      onTap: widget.onTap,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmit,
      textInputAction: widget.lines > 1 ? TextInputAction.newline : (widget.onSubmit != null ? TextInputAction.done : null),
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        hintText: widget.hint,
        hintMaxLines: widget.lines > 1 ? 3 : 1,
        hintStyle: style.copyWith(color: C.muted.withValues(alpha: .8)),
        contentPadding: widget.p ?? pd(16, 12),
      ),
    );
    final row = widget.lead == null && widget.trail == null ? field : hs([if (widget.lead != null) widget.lead!, ex(field), if (widget.trail != null) widget.trail!]);
    if (widget.bare) return row;
    return Opacity(
      opacity: widget.enabled ? 1 : .6,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: widget.bg ?? C.surface,
          borderRadius: BorderRadius.circular(widget.r),
          border: Border.all(color: on ? C.brand : widget.bd ?? C.line),
          boxShadow: on ? [BoxShadow(color: C.brandA(.15), spreadRadius: 4)] : null,
        ),
        child: row,
      ),
    );
  }
}

final digitsOnly = RegExp(r'[0-9০-৯]');
final moneyChars = RegExp(r'[0-9০-৯.,]');
final qtyChars = RegExp(r'[0-9০-৯.]');

Widget _pickerTheme(BuildContext context, Widget? child) {
  final scheme = ColorScheme.fromSeed(seedColor: C.solid, brightness: C.dark ? Brightness.dark : Brightness.light, primary: C.solid, onPrimary: Colors.white, surface: C.surface, onSurface: C.ink);
  return Localizations.override(
    context: context,
    locale: const Locale('bn'),
    delegates: GlobalMaterialLocalizations.delegates,
    child: Theme(data: ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: 'Inter', fontFamilyFallback: const ['Kalpurush']), child: child!),
  );
}

/// <input type="date">; মান ISO ('2027-01-01')
class DateInput extends StatelessWidget {
  const DateInput({super.key, required this.value, required this.onChanged, this.max, this.min, this.clear = false, this.p, this.r = 12});

  final String value;
  final ValueChanged<String> onChanged;
  final String? max, min;
  final bool clear;
  final EdgeInsets? p;
  final double r;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(value);
    final text = date == null ? 'দিন/মাস/বছর' : bnDigits('${'${date.day}'.padLeft(2, '0')}/${'${date.month}'.padLeft(2, '0')}/${date.year}');
    return Tap(
      onTap: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        final first = DateTime.tryParse(min ?? '') ?? DateTime(1950), last = DateTime.tryParse(max ?? '') ?? DateTime(2100);
        var start = date ?? DateTime.parse(todayIso());
        if (start.isAfter(last)) start = last;
        if (start.isBefore(first)) start = first;
        final picked = await showDatePicker(context: context, initialDate: start, firstDate: first, lastDate: last, builder: _pickerTheme);
        if (picked != null) onChanged(isoDay(picked));
      },
      child: box(
        hs([
          ex(T(text, s: 16, max: 1, c: date == null ? C.muted : C.ink)),
          if (clear && date != null) Tap(onTap: () => onChanged(''), label: 'তারিখ মুছুন', child: Padding(padding: pd(6), child: Ic('close', size: 15, c: C.muted))),
          Ic('calendar', size: 16, c: C.ink),
        ]),
        bg: C.surface,
        bd: C.line,
        r: r,
        p: p ?? pd(14, 12),
      ),
    );
  }
}

/// <input type="time">; মান '18:30'
class TimeInput extends StatelessWidget {
  const TimeInput({super.key, required this.value, required this.onChanged, this.p, this.r = 12});

  final String value;
  final ValueChanged<String> onChanged;
  final EdgeInsets? p;
  final double r;

  static String label(String v) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(v);
    if (m == null) return '';
    final h = int.parse(m[1]!);
    return '${bnDigits((h + 11) % 12 + 1)}:${bnDigits(m[2])} ${h < 12 ? 'AM' : 'PM'}';
  }

  @override
  Widget build(BuildContext context) {
    final text = label(value);
    return Tap(
      onTap: () async {
        FocusManager.instance.primaryFocus?.unfocus();
        final at = value.split(':').map(int.tryParse).toList();
        final picked = await showTimePicker(
          context: context,
          initialTime: at.length > 1 && at[0] != null && at[1] != null ? TimeOfDay(hour: at[0]!, minute: at[1]!) : TimeOfDay.now(),
          builder: _pickerTheme,
        );
        if (picked != null) onChanged('${'${picked.hour}'.padLeft(2, '0')}:${'${picked.minute}'.padLeft(2, '0')}');
      },
      child: box(
        hs([
          ex(T(text.isEmpty ? '--:--' : text, s: 16, max: 1, c: text.isEmpty ? C.muted : C.ink)),
          if (text.isNotEmpty) Tap(onTap: () => onChanged(''), label: 'সময় মুছুন', child: Padding(padding: pd(6), child: Ic('close', size: 15, c: C.muted))),
          Ic('clock', size: 16, c: C.ink),
        ]),
        bg: C.surface,
        bd: C.line,
        r: r,
        p: p ?? pd(14, 12),
      ),
    );
  }
}

/// ছোট বোতাম-চিপ বাছাই
class Chips extends StatelessWidget {
  const Chips({super.key, required this.value, required this.onChange, required this.options});

  final String value;
  final ValueChanged<String> onChange;
  final Map<String, String> options;

  @override
  Widget build(BuildContext context) => wr([
        for (final o in options.entries)
          Tap(
            onTap: () => onChange(o.key),
            child: box(T(o.value, s: 14, w: 500, c: o.key == value ? Colors.white : C.ink), bg: o.key == value ? C.solid : C.surface, bd: o.key == value ? C.solid : C.line, r: 6, p: pd(12, 6)),
          ),
      ], gap: 8);
}

/// দুই-তিন ভাগের বাছাই (ধূসর পটভূমিতে সাদা ঘর)
class Segments extends StatelessWidget {
  const Segments({super.key, required this.value, required this.onChange, required this.options, this.s = 13, this.p, this.full = false, this.r = 8, this.pad = 2});

  final String value;
  final ValueChanged<String> onChange;
  final Map<String, String> options;
  final double s, r, pad;
  final EdgeInsets? p;
  final bool full;

  @override
  Widget build(BuildContext context) => box(
        hs([
          for (final o in options.entries)
            () {
              final on = o.key == value;
              final cell = Tap(
                onTap: () => onChange(o.key),
                child: box(T(o.value, s: s, lh: s == 13 ? 22.1 : null, w: 600, c: on ? C.ink : C.muted, align: TextAlign.center), bg: on ? C.surface : null, r: 6, p: p ?? pd(12, 4), shadow: on ? shadowSm : null),
              );
              return full ? ex(cell) : cell;
            }(),
        ], min: !full),
        bg: C.lineA(.5),
        r: r,
        p: pa(pad),
      );
}

/// টিক-ঘর
class Check extends StatelessWidget {
  const Check({super.key, required this.value, required this.onChange, this.label, this.size = 16, this.child});

  final bool value;
  final ValueChanged<bool>? onChange;
  final String? label;
  final Widget? child;
  final double size;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: value ? C.solid : C.surface, borderRadius: BorderRadius.circular(3), border: Border.all(color: value ? C.solid : C.muted, width: 1.2)),
      child: value ? Center(child: Ic('check', size: size - 3, c: Colors.white, stroke: 3.4)) : null,
    );
    return Tap(
      onTap: onChange == null ? null : () => onChange!(!value),
      child: child == null && label == null ? Padding(padding: pa(4), child: mark) : hs([mark, fx(child ?? T(label!, s: 14))], gap: 8, min: true),
    );
  }
}
