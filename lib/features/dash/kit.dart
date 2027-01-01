import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/dash/access.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

export 'package:rbc_flutter_professional/features/dash/access.dart';
export 'package:rbc_flutter_professional/features/fund/common.dart';
export 'package:rbc_flutter_professional/features/fund/shell.dart';
export 'package:rbc_flutter_professional/features/site/web_bits.dart';

/*
 * ড্যাশবোর্ডের সব পাতার সাধারণ অংশ: সার্ভারের অনুরোধ, তালিকার খোঁজা-ছাঁকা-পাতা ভাগ, শিরোনাম।
 */

/// সার্ভারের অনুরোধ; পুরো উত্তর ফেরত দেয়।
Future<dynamic> call(String method, String path, [Object? body]) async {
  final r = await ApiClient.instance.dio.request<dynamic>(path, data: body, options: Options(method: method, sendTimeout: const Duration(seconds: 40), receiveTimeout: const Duration(seconds: 60)));
  return r.data;
}

String queryOf(Map<String, Object?> p) => [for (final e in p.entries) if (e.value != null && e.value != '') '${e.key}=${Uri.encodeQueryComponent('${e.value}')}'].join('&');

/// সার্ভারের নানা মোড়ক খুলে তালিকা: [..], {items}, {payload:{items}}, {payload:[..]}
J pageOf(Object? res) {
  if (res is List) return {'items': res, 'total': res.length, 'pages': 1};
  final m = mapOf(res), p = m['payload'];
  if (p is List) return {'items': p, 'total': p.length, 'pages': 1};
  return p is Map ? mapOf(p) : m;
}

/// ছাঁকা তালিকার সব সারি (`?export=1`)
Future<List<J>> fetchAll(String path, Map<String, Object?> params) async => maps(pageOf(await call('GET', '$path${path.contains('?') ? '&' : '?'}${queryOf({...params, 'export': 1})}'))['items']);

/// লগইন করা মানুষটির তথ্য; একবার এনে মনে রাখা হয়, ড্যাশবোর্ড খুললে নতুন করে আনা হয়।
class MeStore {
  MeStore._();

  static final now = ValueNotifier<Me?>(null);

  static Future<Me> load() async {
    final res = mapOf(await call('GET', '/api/auth/single/user'));
    return now.value = Me(res['payload'] is Map ? mapOf(res['payload']) : res);
  }
}

/// মেনুতে কী দেখানো হবে: রোলে থাকলে, বা সুপার এডমিন আলাদা করে সেই অনুমতি দিয়ে থাকলে
class MenuFor extends StatefulWidget {
  const MenuFor({super.key, required this.builder});

  final Widget Function(BuildContext context, bool Function(String perm, List<String> roles) see) builder;

  @override
  State<MenuFor> createState() => _MenuForState();
}

class _MenuForState extends State<MenuFor> {
  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    if (user != null && MeStore.now.value?.email.toLowerCase() != user.email.toLowerCase()) unawaited(MeStore.load().then<void>((_) {}).catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    return ValueListenableBuilder(
      valueListenable: MeStore.now,
      builder: (context, me, _) => widget.builder(context, (perm, roles) => roles.contains(user?.role) || me != null && me.email.toLowerCase() == user?.email.toLowerCase() && me.perms.contains(perm)),
    );
  }
}

/// অনুমতি জানা হওয়ার পর ভেতরের পাতা
class WithMe extends StatefulWidget {
  const WithMe({super.key, required this.builder, this.fresh = false, this.waiting});

  /// অনুমতি জানার আগে ও ভুল হলে যে খাঁচায় দেখানো হয়
  final Widget Function(Widget child)? waiting;

  final Widget Function(BuildContext context, Me me) builder;
  final bool fresh;

  @override
  State<WithMe> createState() => _WithMeState();
}

class _WithMeState extends State<WithMe> {
  Object? _error;
  String? _email;

  /// অন্য কেউ লগইন করলে আগের জনের তথ্য দেখানো হয় না, নতুন করে আনা হয়
  bool _mine(Me? me) => me != null && me.email.toLowerCase() == _email;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final email = '${context.watch<AuthController>().user?.email}'.toLowerCase();
    if (email == _email) return;
    _email = email;
    if (widget.fresh || !_mine(MeStore.now.value)) _load();
  }

  Future<void> _load() async {
    _error = null;
    try {
      await MeStore.load();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _retry() {
    unawaited(_load());
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Me?>(
        valueListenable: MeStore.now,
        builder: (context, me, _) => me != null && _mine(me)
            ? widget.builder(context, me)
            : (widget.waiting ?? (w) => w)(DashBody(children: [_error != null ? loadFailed(_error!, _retry) : const Loading()])),
      );
}

/// আনা হচ্ছে: ধূসর সারি
class Loading extends StatelessWidget {
  const Loading({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) => vs([for (var i = 0; i < rows; i++) const Skel(h: 52)], gap: 10);
}

/// বিভাগের ভেতরের পাতা: টেনে হালনাগাদ, কিবোর্ড উঠলে জায়গা ছাড়া
class DashBody extends StatelessWidget {
  const DashBody({super.key, required this.children, this.onRefresh, this.scroll});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      controller: scroll,
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: po(l: 16, r: 16, t: 16, b: 96 + MediaQuery.paddingOf(context).bottom),
      children: children,
    );
    return Padding(
      padding: po(b: MediaQuery.viewInsetsOf(context).bottom),
      child: onRefresh == null ? list : PullRefresh(onRefresh: onRefresh!, color: C.brand, child: list),
    );
  }
}

/// পাতার শুরু: ব্যাখ্যা ও কাজের বোতাম। পাতার নাম উপরের বারেই থাকে, তাই [big] না দিলে আবার লেখা হয় না।
class Head extends StatelessWidget {
  const Head(this.title, {super.key, this.sub = '', this.actions = const [], this.big = false});

  final String title, sub;
  final List<Widget> actions;
  final bool big;

  @override
  Widget build(BuildContext context) => Padding(
        padding: po(b: 16),
        child: vs([
          if (big) pageTitle(title),
          if (sub.isNotEmpty) T(sub, s: 13.5, lh: 20, c: C.muted),
          if (actions.isNotEmpty) wr(actions, gap: 8),
        ], gap: 12),
      );
}

/// EmptyState
class Nothing extends StatelessWidget {
  const Nothing(this.title, {super.key, this.text = '', this.child});

  final String title, text;
  final Widget? child;

  @override
  Widget build(BuildContext context) => panel(
        vs([
          Center(child: box(Center(child: Ic('lamp', size: 26, c: C.accent)), w: 56, h: 56, r: 16, bg: C.accent.withValues(alpha: .15))),
          Padding(padding: po(t: 8), child: T(title, w: 600, align: TextAlign.center)),
          if (text.isNotEmpty) T(text, s: 14, c: C.muted, align: TextAlign.center),
          if (child != null) child!,
        ], gap: 8),
        p: pd(24, 48),
      );
}

/// stat-tile
Widget statTile(String label, String value, {Color? c}) => box(
      vs([T(label, s: 11, w: 600, c: C.muted, max: 1), T(value, s: 16, w: 700, c: c, max: 1)], gap: 4),
      bg: C.surface,
      bd: C.line,
      r: 16,
      p: pa(12),
      shadow: shadowSm,
    );

/// .segmented (বড় মাপের)
Widget segmented(Map<String, String> options, String value, ValueChanged<String> onChange) => box(
      hs([
        for (final o in options.entries)
          ex(Tap(
            onTap: () => onChange(o.key),
            child: box(T(o.value, s: 14, w: 600, c: o.key == value ? C.ink : C.muted, align: TextAlign.center, max: 1), bg: o.key == value ? C.surface : null, r: 12, p: pd(4, 10), shadow: o.key == value ? shadowSm : null),
          )),
      ], gap: 4),
      bg: C.ink.withValues(alpha: .06),
      r: 16,
      p: pa(4),
    );

/// AmountInput: ৳ চিহ্নসহ টাকার ঘর
class Amount extends StatelessWidget {
  const Amount({super.key, required this.value, required this.onChanged, this.label = 'টাকার পরিমাণ', this.hint, this.opt, this.sign = true});

  final String value, label;
  final ValueChanged<String> onChanged;
  final String? hint, opt;
  final bool sign;

  @override
  Widget build(BuildContext context) => field(
        label,
        Input(
          value: value,
          onChanged: onChanged,
          number: true,
          allow: moneyChars,
          hint: '0',
          style: ts(18, w: 600),
          lead: sign ? Padding(padding: po(l: 16), child: T('৳', s: 18, w: 600, c: C.muted)) : null,
        ),
        opt: opt,
        hint: hint ?? (numOf(value) > 0 ? '${bn(numOf(value))} টাকা' : 'বাংলা বা ইংরেজি সংখ্যা লেখা যাবে'),
      );
}

/// ফর্মের সাদা ঘর ও জমা দেওয়ার বোতাম
Widget formCard(List<Widget> children, {double gap = 20, double p = 20}) => panel(vs(children, gap: gap), p: pa(p));
Widget saveBtn(String text, VoidCallback? onTap, {bool busy = false}) => Btn(busy ? 'সংরক্ষণ হচ্ছে…' : text, onTap: onTap, busy: busy, full: true, p: pd(24, 12));

/// table-stack-এর এক সারি: নাম ও ডানে অঙ্ক, নিচে ছোট লেখায় বাকি সব
Widget stackRow({required String title, Widget? end, String sub = '', VoidCallback? onTap, List<Widget> act = const [], int i = 0}) {
  final row = box(
    vs([
      hs([ex(T(title, s: 14.7, lh: 24, w: 600, max: 1)), if (end != null) end, ...act], gap: 8),
      if (sub.isNotEmpty) T(sub, s: 12, lh: 18, c: C.muted),
    ], gap: 2),
    bg: i.isOdd ? C.ink.withValues(alpha: .015) : null,
    p: pd(12, 8),
  );
  return onTap == null ? row : Tap(onTap: onTap, child: row);
}

/// তালিকার অবস্থা: পাতা, সাজানো, খোঁজা, তারিখ ও বাড়তি ছাঁকনি
class Paging {
  Paging({this.limit = 20, this.sort = '', this.order = 'desc', Map<String, String> filters = const {}}) : filters = {...filters};

  int page = 1, limit;
  String sort, order, q = '', from = '', to = '';
  final Map<String, String> filters;

  String f(String k) => filters[k] ?? '';
  bool get active => q.isNotEmpty || from.isNotEmpty || to.isNotEmpty || filters.values.any((v) => v.isNotEmpty);
  String get query => queryOf({'page': page, 'limit': limit, 'sort': sort, 'order': order, 'q': q, 'from': from, 'to': to, ...filters});
  void clear() {
    page = 1;
    q = from = to = '';
    filters.updateAll((_, __) => '');
  }
}

/// সাজানোর উপায়: (চাবি, নাম, ছোট আগে, বড় আগে)
typedef Sort = (String, String, String, String);
const ascText = 'ছোট থেকে বড়', descText = 'বড় থেকে ছোট';

/// সার্ভার থেকে পাতা ধরে আনা তালিকা: উপরে টুলবার, নিচে পাতা বদল
class PagedView extends StatefulWidget {
  const PagedView({
    super.key,
    required this.paging,
    required this.load,
    required this.head,
    required this.rows,
    this.hint = 'খুঁজুন',
    this.sorts = const [],
    this.filters,
    this.exports,
    this.unit = 'টি',
    this.empty = 'কিছু পাওয়া যায়নি',
    this.emptyText = '',
    this.dates = true,
    this.search = true,
  });

  final Paging paging;
  final Future<dynamic> Function(Paging p) load;

  /// শিরোনাম ও সারাংশ; আনা শেষ না হলে data খালি
  final List<Widget> Function(J data, bool ready) head;
  final Widget Function(List<J> items, int start, Future<void> Function() reload) rows;
  final String hint, unit, empty, emptyText;
  final List<Sort> sorts;

  /// টুলবারের বাড়তি ছাঁকনি; বদলালে set ডাকতে হয়
  final Widget Function(Paging p, void Function(VoidCallback) set)? filters;
  final List<Widget> Function(Paging p)? exports;
  final bool dates, search;

  @override
  State<PagedView> createState() => PagedViewState();
}

class PagedViewState extends State<PagedView> {
  final _scroll = ScrollController();
  J? _data;
  Object? _error;
  bool _busy = true, _range = false, _more = false;
  int _run = 0;
  Timer? _typing;
  late String _text = widget.paging.q;

  Paging get _p => widget.paging;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _typing?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    final run = ++_run;
    setState(() => _busy = true);
    try {
      final data = pageOf(await widget.load(_p));
      if (!mounted || run != _run) return;
      final pages = numOf(data['pages']).toInt();
      if (pages > 0 && _p.page > pages) {
        _p.page = pages;
        return reload();
      }
      setState(() {
        _data = data;
        _error = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted || run != _run) return;
      setState(() {
        _error = e;
        _busy = false;
      });
    }
  }

  void _set(VoidCallback change, {bool first = true}) {
    change();
    if (first) _p.page = 1;
    _text = _p.q;
    reload();
  }

  void _search(String v) {
    _text = v;
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 400), () {
      if (mounted && v.trim() != _p.q) _set(() => _p.q = v.trim());
    });
  }

  void _go(int page) {
    _set(() => _p.page = page, first: false);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  Widget _toolbar() {
    final extra = widget.filters?.call(_p, _set);
    final dated = _p.from.isNotEmpty || _p.to.isNotEmpty;
    final exports = widget.exports?.call(_p) ?? const <Widget>[];
    final cells = [
      if (widget.dates)
        hs([
          ex(Tap(
            onTap: () => setState(() => _range = true),
            child: box(
              hs([
                Ic('calendar', size: 16, c: dated ? C.brand : C.ink),
                ex(T(rangeLabel(_p.from, _p.to), s: 14, w: 500, c: dated ? C.brand : C.ink, max: 1)),
                Ic('chevron', size: 12, c: C.muted),
              ], gap: 8),
              h: 44,
              bd: dated ? C.brandA(.5) : C.line,
              bg: dated ? C.brandA(.06) : C.surface,
              r: 12,
              p: pd(12),
            ),
          )),
          if (dated) IconBtn(onTap: () => _set(() => _p.from = _p.to = ''), icon: 'close', iconSize: 15, size: 30, label: 'তারিখ বাদ দিন'),
        ]),
      if (widget.sorts.isNotEmpty)
        Pick(
          value: '${_p.sort}:${_p.order}',
          onChange: (v) => _set(() {
            final s = v.split(':');
            _p
              ..sort = s.first
              ..order = s.last;
          }),
          p: pd(12, 11),
          style: ts(14, lh: 20),
          minMenu: 230,
          options: [
            for (final (k, label, asc, desc) in widget.sorts) ...[Opt('$label: $desc', value: '$k:desc'), Opt('$label: $asc', value: '$k:asc')],
          ],
        ),
    ];
    return box(
      vs([
        if (widget.search)
          hs([ex(Input(value: _text, onChanged: _search, hint: widget.hint, p: po(l: 8, r: 12, t: 10, b: 10), lead: Padding(padding: po(l: 12), child: Ic('search', size: 15, c: C.muted)))),
            if (cells.isNotEmpty || exports.isNotEmpty)
              Tap(
                onTap: () => setState(() => _more = !_more),
                label: 'সাজানো ও ডাউনলোড',
                child: box(Center(child: Ic('sliders', size: 19, c: _more || _p.active ? C.brand : C.ink)), w: 46, h: 44, r: 12, bg: _more || _p.active ? C.brandA(.12) : C.surface2, bd: C.line),
              ),
          ], gap: 8),
        if (extra != null) extra,
        if (_more || !widget.search && (cells.isNotEmpty || exports.isNotEmpty) || _p.active)
          Container(
            padding: po(t: widget.search || extra != null ? 12 : 0),
            decoration: BoxDecoration(border: widget.search || extra != null ? topLine() : null),
            child: vs([
              if (_more || !widget.search)
                if (cells.length == 2) hs([for (final c in cells) ex(c)], gap: 8) else ...cells,
              if (_p.active)
                Align(
                  alignment: Alignment.centerRight,
                  child: Tap(onTap: () => _set(_p.clear), child: Padding(padding: pd(12, 8), child: T('✕ ফিল্টার মুছুন', s: 14, w: 600, c: C.danger))),
                ),
              if (exports.isNotEmpty && (_more || !widget.search)) hs([for (final e in exports) ex(e)], gap: 8),
            ], gap: 8),
          ),
      ], gap: 12),
      bg: C.surface,
      bd: C.line,
      r: 16,
      p: pa(12),
      mg: po(b: 16),
      shadow: shadowSm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data ?? const <String, dynamic>{};
    final items = maps(data['items']);
    return Stack(children: [
      DashBody(
        scroll: _scroll,
        onRefresh: reload,
        children: [
          ...widget.head(data, _data != null),
          _toolbar(),
          if (_data == null && _error == null)
            const Loading(rows: 8)
          else if (_error != null)
            loadFailed(_error!, reload)
          else if (items.isEmpty)
            Nothing(widget.empty, text: _p.active ? 'ফিল্টার বদলে আবার দেখুন।' : widget.emptyText)
          else ...[
            AnimatedOpacity(opacity: _busy ? .6 : 1, duration: const Duration(milliseconds: 150), child: widget.rows(items, (_p.page - 1) * _p.limit, reload)),
            Pager(paging: _p, pages: numOf(data['pages']).toInt(), total: numOf(data['total']).toInt(), unit: widget.unit, busy: _busy, onPage: _go, onLimit: (n) => _set(() => _p.limit = n)),
          ],
        ],
      ),
      if (_range)
        RangeSheet(
          from: _p.from,
          to: _p.to,
          onClose: () => setState(() => _range = false),
          onApply: (a, b) {
            setState(() => _range = false);
            _set(() {
              _p
                ..from = a
                ..to = b;
            });
          },
        ),
    ]);
  }
}

/// সারির সাদা ঘর
Widget rowsCard(List<Widget> rows) => box(divided(rows), bg: C.surface, bd: C.line, r: 16, clip: true, shadow: shadowSm);

class Pager extends StatelessWidget {
  const Pager({super.key, required this.paging, required this.pages, required this.total, required this.unit, required this.onPage, required this.onLimit, this.busy = false});

  final Paging paging;
  final int pages, total;
  final String unit;
  final bool busy;
  final ValueChanged<int> onPage, onLimit;

  @override
  Widget build(BuildContext context) {
    if (total == 0) return const SizedBox.shrink();
    final page = paging.page, from = (page - 1) * paging.limit + 1, to = (page * paging.limit).clamp(0, total);
    Widget btn(String text, int to, {bool on = false, String? label}) {
      final off = !on && (busy || to < 1 || to > pages || to == page);
      return Opacity(
        opacity: off ? .4 : 1,
        child: Tap(
          onTap: off || on ? null : () => onPage(to),
          label: label,
          child: box(Center(widthFactor: 1, child: T(text, s: 14, w: 500, c: on ? Colors.white : C.ink)), h: 36, bg: on ? C.solid : C.surface, bd: on ? null : C.line, r: 8, p: pd(14)),
        ),
      );
    }

    return box(
      vs([
        wr([
          TR([sp('মোট '), b(bn(total), c: C.ink), sp('$unit-এর মধ্যে '), b('${bn(from)}–${bn(to)}', c: C.ink)], s: 14, c: C.muted),
          hs([
            T('প্রতি পাতায়', s: 14, c: C.muted),
            SizedBox(
              width: 84,
              child: Pick(value: '${paging.limit}', onChange: (v) => onLimit(int.parse(v)), p: pd(12, 7), style: ts(14, lh: 20), options: [for (final n in const [10, 20, 30, 50, 100]) Opt(bn(n), value: '$n')]),
            ),
          ], gap: 8, min: true),
        ], gap: 16, run: 8),
        if (pages > 1)
          wr([
            btn('«', page == 1 ? 0 : 1, label: 'প্রথম পাতা'),
            btn('‹', page - 1, label: 'আগের পাতা'),
            btn(bn(page), page, on: true),
            T('/ ${bn(pages)}', s: 14, c: C.muted),
            btn('›', page + 1, label: 'পরের পাতা'),
            btn('»', page == pages ? 0 : pages, label: 'শেষ পাতা'),
          ], gap: 6),
      ], gap: 12),
      mg: po(t: 20),
      bg: C.surface2,
      bd: C.line,
      r: 16,
      p: pa(12),
    );
  }
}

const monthsBn = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];

/// দ্রুত বাছাইয়ের সময়সীমা (আজকের তারিখ ধরে)
List<(String, String, String)> rangePresets([DateTime? at]) {
  final t = at ?? DateTime.parse(todayIso());
  String d(int y, int m, int day) => isoDay(DateTime(y, m, day));
  final now = isoDay(t);
  String back(int n) => d(t.year, t.month, t.day - n);
  return [
    ('আজ', now, now),
    ('গতকাল', back(1), back(1)),
    ('শেষ ৭ দিন', back(6), now),
    ('শেষ ৩০ দিন', back(29), now),
    ('এই মাস', d(t.year, t.month, 1), now),
    ('গত মাস', d(t.year, t.month - 1, 1), d(t.year, t.month, 0)),
    ('শেষ ৩ মাস', d(t.year, t.month - 2, 1), now),
    ('এই বছর', d(t.year, 1, 1), now),
    ('গত বছর', d(t.year - 1, 1, 1), d(t.year - 1, 12, 31)),
  ];
}

String rangeLabel(String from, String to, {bool exact = false}) {
  if (from.isEmpty && to.isEmpty) return 'সব সময়';
  if (!exact) {
    for (final (l, a, b) in rangePresets()) {
      if (a == from && b == to) return l;
    }
  }
  String d(String s) => dateBn(s, Df.dMLy).replaceAll(',', '');
  if (from.isNotEmpty && to.isNotEmpty) return from == to ? d(from) : '${d(from)} – ${d(to)}';
  return from.isNotEmpty ? '${d(from)} থেকে' : '${d(to)} পর্যন্ত';
}

/// তারিখের সীমা বাছাই: দ্রুত বাছাই ও শনিবার থেকে শুরু ক্যালেন্ডার
class RangeSheet extends StatefulWidget {
  const RangeSheet({super.key, required this.from, required this.to, required this.onApply, required this.onClose, this.title = 'তারিখ বাছাই', this.apply = 'প্রয়োগ করুন', this.foot = ''});

  final String from, to, title, apply, foot;
  final void Function(String from, String to) onApply;
  final VoidCallback onClose;

  @override
  State<RangeSheet> createState() => _RangeSheetState();
}

class _RangeSheetState extends State<RangeSheet> {
  late String _a = widget.from, _b = widget.to;
  late DateTime _month = DateTime.tryParse(_b.isEmpty ? _a : _b) ?? DateTime.parse(todayIso());

  void _pick(String d) => setState(() {
        if (_a.isEmpty || _b.isNotEmpty) {
          _a = d;
          _b = '';
        } else if (d.compareTo(_a) < 0) {
          _b = _a;
          _a = d;
        } else {
          _b = d;
        }
      });

  void _move(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  Widget _day(String? d, String today) {
    if (d == null) return const SizedBox(height: 38);
    final start = d == _a, end = d == _b, on = start || end;
    final inside = _b.isNotEmpty && d.compareTo(_a) > 0 && d.compareTo(_b) < 0;
    final band = _b.isNotEmpty && _a != _b && (on || inside);
    return Tap(
      onTap: () => _pick(d),
      child: box(
        Center(
          child: box(
            Center(child: T(bn(int.parse(d.substring(8))), s: 14, w: on ? 700 : 400, c: on ? Colors.white : C.ink)),
            w: 36,
            h: 36,
            r: 36,
            bg: on ? C.solid : null,
            bd: d == today && !on ? C.brand : null,
          ),
        ),
        h: 38,
        bg: band ? C.brandA(.1) : null,
        br: !band ? null : BorderRadius.horizontal(left: Radius.circular(start ? 19 : 0), right: Radius.circular(end ? 19 : 0)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = todayIso(), y = _month.year, m = _month.month;
    final lead = (DateTime(y, m).weekday + 1) % 7, days = DateTime(y, m + 1, 0).day;
    final cells = [for (var i = 0; i < lead; i++) null, for (var d = 1; d <= days; d++) isoDay(DateTime(y, m, d))];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final thisYear = int.parse(today.substring(0, 4));
    return Sheet(
      onClose: widget.onClose,
      title: widget.title,
      footer: hs([
        ex(T(rangeLabel(_a, _b, exact: true), s: 13, c: C.muted, max: 2)),
        Btn(widget.apply, onTap: () => widget.onApply(_a, _b.isEmpty ? _a : _b), p: pd(18, 10), s: 14),
      ], gap: 10),
      child: vs([
        wr([
          for (final (l, a, z) in [...rangePresets(), ('সব সময়', '', '')])
            Tap(
              onTap: () => setState(() {
                _a = a;
                _b = z;
                _month = DateTime.tryParse(z) ?? DateTime.parse(today);
              }),
              child: () {
                final on = a == _a && z == _b;
                return box(T(l, s: 13, lh: 20, w: 600, c: on ? Colors.white : C.ink), bg: on ? C.solid : C.ink.withValues(alpha: .05), r: 10, p: pd(12, 6));
              }(),
            ),
        ], gap: 6),
        hs([
          IconBtn(onTap: () => _move(-1), icon: 'arrowLeft', label: 'আগের মাস'),
          ex(Pick(value: '$m', onChange: (v) => setState(() => _month = DateTime(y, int.parse(v))), p: pd(10, 8), style: ts(14, w: 700), options: [for (var i = 0; i < 12; i++) Opt(monthsBn[i], value: '${i + 1}')])),
          SizedBox(
            width: 104,
            child: Pick(value: '$y', onChange: (v) => setState(() => _month = DateTime(int.parse(v), m)), p: pd(10, 8), style: ts(14, w: 700), options: [for (var i = 0; i < 16; i++) Opt(bnDigits(thisYear + 1 - i), value: '${thisYear + 1 - i}')]),
          ),
          IconBtn(onTap: () => _move(1), icon: 'arrowRight', label: 'পরের মাস'),
        ], gap: 4),
        vs([
          hs([for (final d in const ['শনি', 'রবি', 'সোম', 'মঙ্গল', 'বুধ', 'বৃহঃ', 'শুক্র']) ex(T(d, s: 11, lh: 20, w: 600, c: C.muted, align: TextAlign.center))]),
          for (var i = 0; i < cells.length; i += 7) hs([for (final d in cells.sublist(i, i + 7)) ex(_day(d, today))]),
        ], gap: 3),
        if (widget.foot.isNotEmpty) T(widget.foot, s: 12, c: C.muted, align: TextAlign.center),
      ], gap: 14),
    );
  }
}

/// "রূপসী বাংলা ক্লাব - আয়ের বিবরণ - … - ডাউনলোড ০৮-১২-২০২৬ রাত ১১.৪৩"
String niceFileName(String title, {String detail = ''}) {
  final t = dhaka(uiNow());
  String two(int n) => bnDigits('$n'.padLeft(2, '0'));
  final h = t.hour;
  final when = h < 4 ? 'রাত' : h < 6 ? 'ভোর' : h < 12 ? 'সকাল' : h < 15 ? 'দুপুর' : h < 18 ? 'বিকাল' : h < 20 ? 'সন্ধ্যা' : 'রাত';
  return ['রূপসী বাংলা ক্লাব', title, detail, 'ডাউনলোড ${two(t.day)}-${two(t.month)}-${bnDigits(t.year)} $when ${bnDigits(h % 12 == 0 ? 12 : h % 12)}.${two(t.minute)}'].where((x) => x.isNotEmpty).join(' - ');
}

/// তৈরি নথির লেখা-কপি সার্ভারে রাখা ("সংরক্ষিত ডকুমেন্ট")
Future<void> saveDocument(J doc) => call('POST', '/api/v1/documents', doc);
