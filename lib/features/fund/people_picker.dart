import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

String _clean(String v) => v.trim().replaceFirst(RegExp('^@+'), '').toLowerCase().replaceAll(RegExp(r'\s+'), '');
String _key(J p) => str([p['username'], p['ref'], p['name']].firstWhere(truthy, orElse: () => ''));

/// সার্ভারে পাঠানোর রূপ: ইউজারনেম, আর অ্যাকাউন্ট ছাড়া পুরনো সদস্যের জন্য ref
List<J> peopleToServer(List<J> list) => [
      for (final p in list)
        if (truthy(p['username'])) {'username': p['username']} else if (truthy(p['ref'])) {'ref': p['ref']},
    ];

/// ইউজারনেম দিয়ে মানুষ বাছাই।
class PeoplePicker extends StatefulWidget {
  const PeoplePicker({super.key, required this.value, required this.onChange, this.others = const [], this.othersLabel = '', this.label = 'এই তালিকায়', this.hint = 'ইউজারনেম বা নাম লিখুন'});

  final List<J> value, others;
  final ValueChanged<List<J>> onChange;
  final String othersLabel, label, hint;

  @override
  State<PeoplePicker> createState() => _PeoplePickerState();
}

class _PeoplePickerState extends State<PeoplePicker> {
  String _text = '';
  List<J> _list = [];
  bool _loading = false;
  (Color, String)? _note;
  Timer? _wait;
  final _focus = FocusNode();

  String get _q => _clean(_text);

  @override
  void dispose() {
    _wait?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _type(String v) {
    setState(() {
      _text = v;
      _note = null;
      _loading = _q.isNotEmpty;
      if (_q.isEmpty) _list = [];
    });
    _wait?.cancel();
    final q = _q;
    if (q.isEmpty) return;
    _wait = Timer(const Duration(milliseconds: 250), () async {
      var list = <J>[];
      try {
        list = await FundApi.people(q);
      } catch (_) {}
      if (!mounted || q != _q) return;
      setState(() {
        _list = list;
        _loading = false;
      });
    });
  }

  bool _has(List<J> list, J p) => list.any((x) => x['username'] == p['username']);

  void _add(J p) {
    final name = '@${p['username']}';
    if (_has(widget.value, p)) return setState(() => _note = (tone('amber', 700, 300), '$name আগে থেকেই ${widget.label} আছেন'));
    if (_has(widget.others, p)) return setState(() => _note = (tone('amber', 700, 300), '$name ${widget.othersLabel} হিসেবে আছেন; আগে সেখান থেকে সরান'));
    widget.onChange([...widget.value, {'username': p['username'], 'name': p['name']}]);
    _focus.unfocus();
    setState(() {
      _text = '';
      _list = [];
      _note = (tone('emerald', 600, 400), '${truthy(p['name']) ? p['name'] : name} যোগ হলো');
    });
  }

  void _enter() {
    final exact = _list.where((p) => p['username'] == _q).firstOrNull ?? _list.firstOrNull;
    if (exact != null) return _add(exact);
    if (_q.isNotEmpty && !_loading) {
      setState(() => _note = (tw('rose', 600), '@$_q নামে কোনো অ্যাকাউন্ট নেই। তাঁকে আগে এই সাইটে লগইন করতে বলুন, তারপর প্রোফাইল থেকে ইউজারনেম জেনে নিন।'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final missing = _q.length >= 3 && !_loading && _list.isEmpty;
    return vs([
      if (widget.value.isNotEmpty)
        Padding(
          padding: po(b: 8),
          child: wr([
            for (final p in widget.value)
              () {
                final none = truthy(p['noAccount']);
                final name = str(p['name']), user = str(p['username']);
                return box(
                  hs([
                    avatar(name.isEmpty ? user : name, size: 24, s: 12, bg: C.brandA(.15)),
                    fx(TR([
                      sp(name.isEmpty ? '@$user' : name),
                      if (user.isNotEmpty && name.isNotEmpty) sp(' @$user', s: 12, c: C.muted, mono: true),
                      if (none) sp(' অ্যাকাউন্ট নেই', s: 12, c: tone('amber', 700, 300)),
                    ], s: 14, max: 1)),
                    Tap(
                      onTap: () {
                        widget.onChange([for (final x in widget.value) if (_key(x) != _key(p)) x]);
                        setState(() => _note = null);
                      },
                      label: '$name সরান',
                      child: SizedBox.square(dimension: 24, child: Center(child: Ic('close', size: 15, c: C.muted))),
                    ),
                  ], gap: 6, min: true),
                  bd: none ? dl(tw('amber', 300), tw('amber', 500, .4)) : C.line,
                  bg: none ? tint('amber') : C.lineA(.35),
                  r: 99,
                  p: po(l: 4, t: 4, b: 4, r: 6),
                );
              }(),
          ], gap: 6),
        ),
      Input(
        value: _text,
        focus: _focus,
        hint: widget.hint,
        onChanged: _type,
        onSubmit: (_) => _enter(),
        lead: Padding(padding: po(l: 14), child: T('@', c: C.muted)),
        p: po(l: 4, r: 16, t: 12, b: 12),
      ),
      if (_q.isNotEmpty && (_list.isNotEmpty || _loading || missing))
        box(
          vs([
            if (_loading && _list.isEmpty) Padding(padding: pd(12, 8), child: T('খোঁজা হচ্ছে…', s: 14, c: C.muted)),
            if (missing) Padding(padding: pd(12, 8), child: T('@$_q নামে কেউ নেই', s: 14, c: tw('rose', 600))),
            for (final p in _list)
              Tap(
                onTap: () => _add(p),
                child: box(
                  hs([
                    avatar(str(truthy(p['name']) ? p['name'] : p['username']), size: 32),
                    ex(vs([T(str(truthy(p['name']) ? p['name'] : p['username']), w: 500, max: 1), T('@${p['username']}', s: 12, c: C.muted, max: 1, mono: true)])),
                    if (_has(widget.value, p) || _has(widget.others, p))
                      badge(_has(widget.value, p) ? '${widget.label} আছেন' : widget.othersLabel, bg: C.lineA(.6), c: C.muted, r: 99, w: 400),
                  ], gap: 10),
                  r: 6,
                  p: pd(10, 8),
                  bg: p == _list.first ? C.brandA(.1) : null,
                ),
              ),
          ]),
          mg: po(t: 4),
          p: pa(4),
          r: 8,
          bd: C.line,
          bg: C.surface,
          shadow: shadowLg,
        ),
      ConstrainedBox(constraints: const BoxConstraints(minHeight: 16), child: Padding(padding: po(t: 4), child: T(_note?.$2 ?? '', s: 12, c: _note?.$1))),
    ]);
  }
}
