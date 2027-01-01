import 'dart:async';

import 'package:flutter/material.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/plan_common.dart' show timeRange;
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_data.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_list.dart';
import 'package:share_plus/share_plus.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

const _ink = Color(0xFF3B2A00);
Color _white(double a) => Colors.white.withValues(alpha: a);

Widget _glow(Color c, double size) => IgnorePointer(child: box(null, w: size, h: size, r: size, grad: RadialGradient(colors: [c, c, c.withValues(alpha: 0)], stops: const [0, .45, 1])));

/// ইন্ডিগো ব্যানার, দুই কোণে হালকা আলো
class SuchiHero extends StatelessWidget {
  const SuchiHero(this.child, {super.key, required this.p});

  final Widget child;
  final EdgeInsets p;

  @override
  Widget build(BuildContext context) {
    return box(
      Stack(children: [
        Positioned(right: -100, top: -116, child: _glow(_white(.1), 328)),
        Positioned(left: 40, bottom: -132, child: _glow(const Color(0xFFFCD34D).withValues(alpha: .12), 296)),
        Padding(padding: p, child: child),
      ]),
      r: 24,
      clip: true,
      shadow: const [BoxShadow(color: Color(0x1A000000), offset: Offset(0, 20), blurRadius: 25, spreadRadius: -5)],
      grad: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF2A2185), Color(0xFF3B2FC9), Color(0xFF6840E6)]),
    );
  }
}

Widget heroBadge(String text) => Align(
      alignment: Alignment.centerLeft,
      child: box(hs([const Ic('calendar', size: 14, c: Colors.white), T(text, s: 12.5, w: 600, c: Colors.white, track: .3)], gap: 8, min: true), bg: _white(.12), bd: _white(.2), r: 99, p: pd(12, 4)),
    );

String rangeText(Span s, {bool year = false}) => s.start.isEmpty ? '' : '${dateBn(s.start, Df.dML)}${s.end != s.start ? ' – ${dateBn(s.end, year ? Df.dMLy : Df.dML)}' : ''}';

class PulseDot extends StatefulWidget {
  const PulseDot({super.key, this.size = 10, required this.c});

  final double size;
  final Color c;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(seconds: 1), lowerBound: .4, value: 1)..repeat(reverse: true);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _a, child: box(null, w: widget.size, h: widget.size, r: 99, bg: widget.c));
}

/// একটি অনুষ্ঠানের খোলা কর্মসূচি, দায়িত্ব, কৃতজ্ঞতা ও কমিটি।
class SuchiPage extends StatelessWidget {
  const SuchiPage({super.key, required this.id, this.part = '', this.only = false});

  final String id;

  /// 'committee' হলে সরাসরি কমিটির অংশে
  final String part;

  /// এটিই একমাত্র খোলা কর্মসূচি, তাই "সব কর্মসূচি"-তে যাওয়ার কিছু নেই
  final bool only;

  @override
  Widget build(BuildContext context) => WebFrame(child: _Body(id: id, part: part, only: only));
}

class _Body extends StatefulWidget {
  const _Body({required this.id, required this.part, required this.only});

  final String id, part;
  final bool only;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  static final _cache = <String, J>{};

  late J? _data = _cache[widget.id];
  Object? _error;
  String? _day;
  late Timer _clock;
  final _tick = ValueNotifier(0);
  final _plan = GlobalKey(), _committee = GlobalKey(), _thanks = GlobalKey();
  late String _jump = widget.part;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick.value++);
    _load();
  }

  @override
  void dispose() {
    _clock.cancel();
    _tick.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await SuchiApi.plan(widget.id);
      _cache[widget.id] = d;
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = null;
      });
      if (_jump.isNotEmpty) {
        final part = _jump;
        _jump = '';
        WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(part));
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _goTo(String part) {
    final c = {'plan': _plan, 'committee': _committee, 'thanks': _thanks}[part]?.currentContext;
    if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
  }

  void _all() => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const SuchiListPage()));

  @override
  Widget build(BuildContext context) {
    final d = _data, title = d == null ? 'কর্মসূচি' : str(mapOf(d['event'])['title']);
    return Column(children: [
      TopBar(
        title: title,
        subtitle: 'অনুষ্ঠানের কর্মসূচি',
        onBack: () => Navigator.maybePop(context),
        right: [if (d != null) IconBtn(icon: 'share', iconSize: 19, size: 40, label: 'শেয়ার', onTap: () => Share.share('$title · কর্মসূচি\n${AppConfig.websiteUrl}/suchi/${widget.id}'))],
      ),
      ex(d == null
          ? _error == null
              ? Padding(padding: pa(16), child: vs([const Skel(h: 224, r: 24), const Skel(h: 320, r: 24, a: .4)], gap: 24))
              : _failed()
          : _page(d)),
    ]);
  }

  Widget _failed() => Center(
        child: SingleChildScrollView(
          padding: pa(16),
          child: vs([
            Center(child: iconBox('calendar', size: 64, icon_: 30, r: 16, bg: C.brandA(.1), c: C.brand)),
            gapH(16),
            T(errText(_error!), s: 20, w: 700, align: TextAlign.center),
            gapH(20),
            Center(
              child: hs([
                Btn.soft('আবার চেষ্টা', onTap: () {
                  setState(() => _error = null);
                  _load();
                }),
                if (!widget.only) Btn('সব কর্মসূচি', onTap: _all),
              ], gap: 10, min: true),
            ),
          ]),
        ),
      );

  /// প্রতি সেকেন্ডে শুধু এই অংশটুকু বদলায়
  Widget _live(Widget Function(DateTime now) build) => ValueListenableBuilder(valueListenable: _tick, builder: (_, __, ___) => build(uiNow().toUtc()));

  Widget _page(J d) {
    final event = mapOf(d['event']), items = maps(d['items']), committee = maps(d['committee']);
    final today = truthy(d['today']) ? str(d['today']) : todayIso(), span = Span(event, today);
    final term = str(event['title']).contains('পূজা') ? 'পূজা' : 'অনুষ্ঠান';
    const dated = {'program', 'duty', 'seva', 'task'};
    final days = {for (final r in items) if (dated.contains(r['type'])) str(r['date'])}.toList()..sort((a, b) => a.isEmpty ? 1 : b.isEmpty ? -1 : a.compareTo(b));
    final active = days.contains(_day) ? _day! : days.contains(today) ? today : days.where((x) => x.compareTo(today) > 0).firstOrNull ?? days.firstOrNull ?? '';
    List<J> of(String t) => [for (final r in items) if (r['type'] == t && str(r['date']) == active) r];
    final program = of('program'), duty = of('duty'), seva = of('seva'), task = of('task');
    final thanks = [for (final r in items) if (const {'gift', 'mandap', 'borrow'}.contains(r['type'])) r];
    return PullRefresh(
      onRefresh: _load,
      color: C.brand,
      child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Padding(padding: po(l: 16, r: 16, t: 20), child: _hero(event, items, span, term))),
        if (committee.isNotEmpty)
          SliverPadding(
            padding: po(t: 20),
            sliver: PinnedHeaderSliver(
              child: box(
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: pd(16, 6),
                  child: hs([
                    for (final (k, l, ic) in [('plan', 'কর্মসূচি', 'calendar'), ('committee', 'আয়োজক কমিটি', 'users'), if (thanks.isNotEmpty) ('thanks', 'কৃতজ্ঞতা', 'heart')])
                      Tap(onTap: () => _goTo(k), child: Padding(padding: pd(14, 8), child: hs([Ic(ic, size: 15, c: C.muted), T(l, s: 14.5, w: 600, c: C.muted)], gap: 8, min: true))),
                  ], gap: 4, min: true),
                ),
                bg: C.surface2,
                border: bottomLine(),
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: po(l: 16, r: 16, b: 64 + MediaQuery.paddingOf(context).bottom),
            child: vs([
              KeyedSubtree(key: _plan, child: vs([
                gapH(32),
                T('কর্মসূচি', s: 13, w: 700, c: C.brand),
                const T('দিনভিত্তিক আয়োজন', s: 24, w: 700),
              ])),
              if (days.length > 1) _days(days, active, today),
              gapH(24),
              vs([
                if (active.isNotEmpty) TR([b(dateBn(active, Df.wdm)), if (active == today) sp('  · আজ', s: 14, w: 600, c: C.brand)], s: 20),
                if (program.isNotEmpty) _card('কর্মসূচি', 'calendar', program.length, _live((now) => vs([for (final (i, r) in program.indexed) _program(r, whenOf(r, now), i == program.length - 1)]))),
                if (duty.isNotEmpty) _card('দায়িত্ব', 'users', duty.length, _live((now) => vs([for (final r in duty) _duty(r, whenOf(r, now))], gap: 12))),
                if (seva.isNotEmpty) _card('সেবা ও আপ্যায়ন', 'heart', seva.length, divided([for (final (i, r) in seva.indexed) _seva(r, i == 0, i == seva.length - 1)])),
                if (task.isNotEmpty) _card('প্রস্তুতি', 'check', task.length, _tasks(task)),
                if (items.isEmpty) _nothing('কর্মসূচি শিগগিরই দেওয়া হবে।') else if (program.isEmpty && duty.isEmpty && seva.isEmpty && task.isEmpty) _nothing('এই দিনের কিছু প্রকাশ করা হয়নি।'),
                if (program.isNotEmpty || duty.isNotEmpty)
                  _surface(vs([
                    T('এই দিনের সারাংশ', s: 13, w: 700, c: C.muted),
                    gapH(12),
                    grid([
                      for (final (l, n) in [('কর্মসূচি', program.length), ('দায়িত্ব', duty.length), ('সেবা', seva.length)])
                        box(vs([T(l, s: 12, lh: 20.4, c: C.muted, align: TextAlign.center), T(bn(n), s: 20, w: 700, c: C.brand, align: TextAlign.center)]), bg: C.brandA(.06), r: 12, p: pd(4, 12)),
                    ], cols: 3),
                  ])),
                if (thanks.isNotEmpty) KeyedSubtree(key: _thanks, child: _gratitude(thanks)),
                if (!widget.only) Btn.soft('সব কর্মসূচি দেখুন →', s: 14, r: 16, full: true, p: pd(16, 12), onTap: _all),
              ], gap: 24),
              if (committee.isNotEmpty) Padding(key: _committee, padding: po(t: 56), child: CommitteeBoard(list: committee, title: str(event['title']), place: str(event['place']), term: term)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _nothing(String text) => Dashed(r: 24, p: pd(16, 48), child: T(text, c: C.muted, align: TextAlign.center));
  Widget _surface(Widget child) => box(child, bg: C.surface, bd: C.line, r: 16, p: pa(20), shadow: shadowSm);

  Widget _card(String title, String icon, int count, Widget child) => _surface(vs([
        hs([
          iconBox(icon, bg: C.brandA(.1), c: C.brand),
          ex(T(title, s: 17, w: 700)),
          box(T('${bn(count)}টি', s: 12, lh: 20.4, w: 600, c: C.muted), bg: C.lineA(.6), r: 99, p: pd(8, 2)),
        ], gap: 10),
        gapH(16),
        child,
      ]));

  // ---------- উপরের অংশ ----------
  Widget _hero(J event, List<J> items, Span s, String term) {
    Widget tag(String icon, String text) => box(hs([Ic(icon, size: 14, c: Colors.white), fx(T(text, s: 14, lh: 23.8, c: Colors.white))], gap: 6, min: true), bg: const Color(0x26000000), r: 8, p: pd(10, 4));
    return SuchiHero(
      vs([
        heroBadge('রূপসী বাংলা ক্লাব · কর্মসূচি'),
        gapH(12),
        T(str(event['title']), s: 29.6, lh: 37, w: 700, c: Colors.white),
        gapH(12),
        wr([
          if (s.start.isNotEmpty) tag('calendar', rangeText(s, year: true)),
          if (truthy(event['place'])) tag('pin', str(event['place'])),
          if (s.running && s.total > 1) box(T('${bn(s.dayNo)}ম দিন · মোট ${bn(s.total)} দিন', s: 14, lh: 23.8, w: 600, c: _ink), bg: const Color(0xFFFCD34D).withValues(alpha: .9), r: 8, p: pd(10, 4)),
        ], gap: 8),
        gapH(24),
        box(_live((now) => _countdown(items, s, term, now)), bg: _white(.1), bd: _white(.2), r: 16, p: pa(16)),
      ]),
      p: pa(20),
    );
  }

  Widget _countdown(List<J> items, Span s, String term, DateTime now) {
    Widget head(String t) => T(t, s: 13, w: 600, c: _white(.75));
    final opens = s.opensAt;
    if (opens != null && now.isBefore(opens)) return vs([head('$term শুরু হতে বাকি'), _boxes(opens.difference(now))]);
    if (s.over) {
      return Padding(
        padding: pd(0, 8),
        child: vs([T('$term সমাপ্ত', s: 24, w: 700, c: Colors.white, align: TextAlign.center), gapH(4), T('সবার সহযোগিতার জন্য আন্তরিক ধন্যবাদ।', s: 14, lh: 23.8, c: _white(.8), align: TextAlign.center)]),
      );
    }
    final timed = [
      for (final r in items)
        if (r['type'] == 'program')
          if (whenOf(r, now) case final When w) (r, w),
    ]..sort((a, b) => a.$2.start.compareTo(b.$2.start));
    final live = timed.where((x) => x.$2.kind == 'live').firstOrNull, next = timed.where((x) => x.$2.kind == 'soon').firstOrNull;
    final green = tw('emerald', 400), mint = tw('emerald', 200);
    return vs([
      if (live != null)
        box(
          vs([
            hs([PulseDot(c: green), T('এখন চলছে', s: 12.5, w: 600, c: mint)], gap: 8),
            gapH(2),
            T(str(live.$1['title']), s: 17, w: 700, c: Colors.white, max: 1),
            if (live.$2.left > Duration.zero) TR([sp('শেষ হতে '), b(shortLeft(live.$2.left), c: _white(.8))], s: 13, c: _white(.8)),
          ]),
          bg: green.withValues(alpha: .15),
          bd: tw('emerald', 300, .3),
          r: 12,
          p: pd(12, 8),
          mg: po(b: 12),
        )
      else if (s.running)
        Padding(padding: po(b: 8), child: hs([PulseDot(c: green), T('$term চলছে', s: 14, lh: 23.8, w: 600, c: mint)], gap: 8)),
      if (next != null) ...[
        head('পরের কর্মসূচি'),
        gapH(2),
        T(str(next.$1['title']), s: 18, w: 700, c: Colors.white, max: 1),
        T('${dateBn(next.$1['date'], Df.wsdm).split(' ').first} ${dateBn(next.$1['date'])} · ${timeRange(next.$1)}', s: 13, c: _white(.75)),
        _boxes(next.$2.left, small: true),
      ] else
        T(s.running ? 'আজকের প্রকাশিত সব কর্মসূচি শেষ হয়েছে।' : 'সময়সহ কোনো কর্মসূচি এখনো দেওয়া হয়নি।', s: 14, lh: 23.8, c: _white(.8)),
    ]);
  }

  Widget _boxes(Duration d, {bool small = false}) => Padding(
        padding: po(t: 8),
        child: grid([
          for (final (l, n) in [('দিন', d.inDays), ('ঘণ্টা', d.inHours % 24), ('মিনিট', d.inMinutes % 60), ('সেকেন্ড', d.inSeconds % 60)])
            box(
              vs([
                T(two(n), s: small ? 24 : 30.4, lh: small ? 24 : 30.4, w: 700, c: const Color(0xFF2A2185), align: TextAlign.center),
                gapH(4),
                T(l, s: 11.5, w: 500, c: const Color(0xFF5B5790), align: TextAlign.center, max: 1),
              ]),
              bg: _white(.95),
              r: 12,
              p: pd(4, 8),
              shadow: shadowSm,
            ),
        ], cols: 4, gap: small ? 6 : 8),
      );

  // ---------- দিন বাছাই ----------
  Widget _days(List<String> days, String active, String today) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: po(t: 22, b: 4),
          child: hs([
            for (final k in days)
              Tap(
                onTap: () => setState(() => _day = k),
                child: Stack(clipBehavior: Clip.none, children: [
                  box(
                    vs([
                      T(k.isEmpty ? 'তারিখ ছাড়া' : dateBn(k, Df.wdm).split(' ').first, s: 11.5, c: k == active ? _white(.8) : C.muted),
                      T(k.isEmpty ? 'অন্যান্য' : dateBn(k), s: 15, w: 700, c: k == active ? Colors.white : C.ink),
                    ], x: left),
                    bg: k == active ? C.solid : C.surface,
                    bd: k == active ? C.solid : C.line,
                    r: 16,
                    p: pd(16, 8),
                  ),
                  if (k == today) Positioned(right: -4, top: -6, child: box(const T('আজ', s: 10.5, w: 700, c: _ink), bg: tw('amber', 400), r: 99, p: pd(6))),
                ]),
              ),
          ], gap: 8, min: true),
      );

  // ---------- অবস্থা ও সারি ----------
  Widget _status(When? s) {
    if (s == null) return const SizedBox.shrink();
    return switch (s.kind) {
      'live' => box(
          hs([PulseDot(size: 6, c: tw('emerald', 500)), T('চলছে${s.left > Duration.zero ? ' · শেষ ${shortLeft(s.left)}' : ''}', s: 12, lh: 20.4, w: 600, c: tone('emerald', 700, 300))], gap: 6, min: true),
          bg: tw('emerald', 500, .12),
          r: 99,
          p: pd(10, 2),
        ),
      'soon' => box(hs([Ic('clock', size: 12, c: C.brand), T('শুরু ${shortLeft(s.left)} পর', s: 12, lh: 20.4, w: 600, c: C.brand)], gap: 4, min: true), bg: C.brandA(.1), r: 99, p: pd(10, 2)),
      _ => box(T('শেষ', s: 12, lh: 20.4, c: C.muted), bg: C.lineA(.6), r: 99, p: pd(10, 2)),
    };
  }

  Color _edge(When? s) => s?.kind == 'live' ? tw('emerald', 400, .6) : C.line;
  Color? _fill(When? s) => s?.kind == 'live' ? tw('emerald', 500, .05) : null;

  Widget _program(J r, When? s, bool last) {
    final times = timeRange(r).split(' – '), dot = s?.kind == 'live' ? tw('emerald', 500) : s?.kind == 'done' ? C.line : C.solid;
    return Stack(children: [
      if (!last) Positioned(left: 95, top: 16, bottom: 0, child: Container(width: 1, color: C.line)),
      Padding(
        padding: po(b: last ? 0 : 20),
        child: hs([
          SizedBox(
            width: 73.6,
            child: vs([
              gapH(2),
              T(times.first.isEmpty ? '—' : times.first, s: 14, lh: 23.8, w: 700, align: TextAlign.right),
              if (times.length > 1) T('${times[1]} পর্যন্ত', s: 12, lh: 20.4, c: C.muted, align: TextAlign.right),
            ]),
          ),
          // চারপাশে কার্ডের রঙের বলয়, যাতে দাগ ছুঁয়ে না থাকে
          Container(
            width: 20,
            height: 20,
            margin: po(t: 2, l: 12, r: 12),
            padding: pa(4),
            decoration: BoxDecoration(color: C.surface, shape: BoxShape.circle),
            child: DecoratedBox(decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          ),
          ex(Opacity(
            opacity: s?.kind == 'done' ? .7 : 1,
            child: box(
              vs([
                Wrap(spacing: 12, runSpacing: 4, alignment: WrapAlignment.spaceBetween, children: [T(str(r['title']), s: 16, lh: 22, w: 600), _status(s)]),
                if (truthy(r['place'])) Padding(padding: po(t: 4), child: hs([Ic('pin', size: 13, c: C.muted), ex(T(str(r['place']), s: 13, c: C.muted))], gap: 4)),
              ]),
              bg: _fill(s),
              bd: _edge(s),
              r: 16,
              p: pd(16, 12),
            ),
          )),
        ], x: top),
      ),
    ]);
  }

  Widget _duty(J r, When? s) {
    final people = r['people'] is List ? [for (final p in r['people'] as List) '$p'] : const <String>[], time = timeRange(r);
    return box(
      vs([
        hs([
          ex(T(str(r['title']), lh: 23.4, w: 600)),
          r['status'] == 'done' ? box(T('সম্পন্ন', s: 11.5, w: 600, c: C.success), bg: C.success.withValues(alpha: .1), r: 99, p: pd(10)) : _status(s),
        ], gap: 8, x: top),
        gapH(4),
        hs([Ic('clock', size: 13, c: C.muted), ex(T('${time.isEmpty ? 'সারাদিন' : time}${truthy(r['place']) ? ' · ${r['place']}' : ''}', s: 13, c: C.muted))], gap: 4),
        if (people.isNotEmpty || truthy(r['group']))
          Padding(
            padding: po(t: 12),
            child: wr([
              for (final p in people) box(T(p, s: 13, w: 500, c: C.brand), bg: C.brandA(.08), r: 99, p: pd(10, 2)),
              if (truthy(r['group'])) box(T('দল: ${r['group']}', s: 13, c: C.muted), bd: C.line, r: 99, p: pd(10, 2)),
            ], gap: 6),
          ),
      ]),
      bg: _fill(s),
      bd: _edge(s),
      r: 16,
      p: pa(16),
    );
  }

  Widget _seva(J r, bool first, bool last) => Padding(
        padding: po(t: first ? 0 : 12, b: last ? 0 : 12),
        child: hs([
          ex(vs([T(str(r['title']), w: 500), if (truthy(r['person'])) T(joinParts([r['person'], timeRange(r)]), s: 14, lh: 23.8, c: C.muted)])),
          if (truthy(r['headcount'])) box(T('${bn(r['headcount'])} জন', s: 13, w: 600), bg: C.lineA(.5), r: 8, p: pd(8, 2)),
        ], gap: 12),
      );

  Widget _tasks(List<J> rows) {
    final done = rows.where((r) => r['status'] == 'done').length;
    return vs([
      hs([ex(T('${bn(done)} / ${bn(rows.length)} সম্পন্ন', s: 13, c: C.muted)), T('${bn((done / rows.length * 100).round())}%', s: 13, w: 600, c: C.muted)]),
      gapH(6),
      Bar(done, rows.length, c: tw('emerald', 500), track: C.lineA(.6)),
      gapH(16),
      for (final (i, r) in rows.indexed)
        () {
          final ok = r['status'] == 'done', doing = r['status'] == 'doing';
          return box(
            hs([
              box(Center(child: ok ? const Ic('check', size: 11, c: Colors.white, stroke: 3) : T(doing ? '…' : '', s: 11, lh: 14, c: _ink)), w: 20, h: 20, r: 99, bg: ok ? tw('emerald', 500) : doing ? tw('amber', 400) : null, bd: ok || doing ? null : C.line),
              ex(T(str(r['title']), s: 15, max: 1, c: ok ? C.muted : null, deco: ok ? TextDecoration.lineThrough : null)),
              T(ok ? 'সম্পন্ন' : doing ? 'চলছে' : 'বাকি', s: 12, lh: 20.4, c: C.muted),
            ], gap: 10),
            bd: C.line,
            r: 12,
            p: pd(12, 8),
            mg: po(t: i == 0 ? 0 : 8),
          );
        }(),
    ]);
  }

  Widget _gratitude(List<J> rows) => _surface(vs([
        hs([iconBox('heart', size: 32, icon_: 16, r: 8, bg: tw('amber', 400, .15), c: tone('amber', 600, 300)), const T('কৃতজ্ঞতা', s: 15, w: 700)], gap: 8),
        gapH(4),
        T('যাঁরা দান ও সহযোগিতা করেছেন', s: 13, c: C.muted),
        gapH(12),
        divided([
          for (final r in rows)
            Padding(
              padding: pd(0, 10),
              child: hs([
                ex(T(str(r['person']), s: 14.5, w: 500)),
                ex(T('${str(r['title'])}${truthy(r['qty']) ? ' ${'${bn(r['qty'])} ${str(r['unit'])}'.trim()}' : ''}${r['type'] == 'borrow' ? ' (ধার)' : ''}', s: 13, c: C.muted, align: TextAlign.right)),
              ], gap: 12),
            ),
        ]),
      ]));
}

// ---------- কমিটি ----------
final _knot = parseSvgPathData('M96 12c6-9 16-9 24 0 8-9 18-9 24 0-6 9-16 9-24 0-8 9-18 9-24 0Z');

class _Flourish extends CustomPainter {
  _Flourish(this.c);

  final Color c;

  @override
  void paint(Canvas canvas, Size size) {
    final k = (size.width / 240).clamp(0.0, size.height / 24), line = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..translate((size.width - 240 * k) / 2, (size.height - 24 * k) / 2)
      ..scale(k);
    final faint = Paint()
      ..color = c.withValues(alpha: .55)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(4, 12), const Offset(88, 12), faint)
      ..drawLine(const Offset(152, 12), const Offset(236, 12), faint)
      ..drawPath(_knot, line..strokeWidth = 1.4)
      ..drawCircle(const Offset(120, 12), 2.6, Paint()..color = c);
    for (final x in [90.0, 150.0]) {
      canvas.drawCircle(Offset(x, 12), 1.6, Paint()..color = c.withValues(alpha: .7));
    }
  }

  @override
  bool shouldRepaint(_Flourish old) => old.c != c;
}

/// ❖ চিহ্ন; সব ফোনের ফন্টে এটি থাকে না, তাই আঁকা
class _Diamond extends CustomPainter {
  _Diamond(this.c);

  final Color c;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 4.4, m = size.width / 2, paint = Paint()..color = c;
    for (final o in [Offset(m, r), Offset(m, size.height - r), Offset(r, m), Offset(size.width - r, m)]) {
      canvas.drawPath(Path()..addPolygon([o.translate(0, -r), o.translate(r, 0), o.translate(0, r), o.translate(-r, 0)], true), paint);
    }
  }

  @override
  bool shouldRepaint(_Diamond old) => old.c != c;
}

/// আয়োজক কমিটি: কারুকাজ করা মাথা, পদাধিকারীরা পদের ক্রমে, উপদেষ্টা আলাদা, সদস্যরা ❖ চিহ্নে।
class CommitteeBoard extends StatelessWidget {
  const CommitteeBoard({super.key, required this.list, required this.title, required this.place, required this.term});

  final List<J> list;
  final String title, place, term;

  @override
  Widget build(BuildContext context) {
    final board = boardOf(list);
    Widget line(bool flip) => ex(SizedBox(height: 1, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: flip ? [C.line, C.lineA(0)] : [C.lineA(0), C.line])))));
    Widget heading(String t) => Padding(padding: po(t: 40, b: 20), child: hs([line(false), T(t, s: 15, w: 700, c: C.brand), line(true)], gap: 16));
    Widget names(List<J> people) => vs([
          for (final m in people)
            vs([
              Padding(
                padding: po(b: 10),
                child: hs([
                  CustomPaint(size: const Size.square(10), painter: _Diamond(tone('amber', 600, 300))),
                  ex(T(str(m['name']), s: 16, lh: 27.2, w: 600)),
                  T(truthy(m['post']) ? str(m['post']) : 'সদস্য', s: 13, c: C.muted),
                ], gap: 10),
              ),
              Dashed(r: 0, child: const SizedBox(height: 1, width: double.infinity)),
            ]),
        ], gap: 10);
    Widget flourish(double w, double h, Color c) => Center(child: CustomPaint(size: Size(w, h), painter: _Flourish(c)));
    return box(
      Stack(children: [
        Positioned(left: -108, top: -108, child: _glow(C.brandA(.06), 280)),
        Positioned(right: -92, bottom: -124, child: _glow(tw('amber', 400, .1), 296)),
        Positioned.fill(child: Padding(padding: pa(8), child: box(null, bd: C.brandA(.15), r: 20))),
        Padding(
          padding: pd(20, 40),
          child: vs([
            flourish(224, 24, C.brand),
            gapH(12),
            T('রূপসী বাংলা ক্লাব', s: 13, w: 600, c: C.muted, track: 2.3, align: TextAlign.center),
            gapH(8),
            T(title, s: 27.2, lh: 34, w: 700, c: C.brand, align: TextAlign.center),
            gapH(8),
            T(term == 'পূজা' || title.contains('উৎসব') || title.contains('োৎসব') ? 'উদযাপন কমিটি' : 'আয়োজক কমিটি', s: 18, w: 600, align: TextAlign.center),
            if (place.isNotEmpty) Padding(padding: po(t: 4), child: T(place, s: 14, lh: 23.8, c: C.muted, align: TextAlign.center)),
            gapH(16),
            flourish(160, 20, tw('amber', 500)),
            if (board.lead.isNotEmpty) ...[
              heading('পদাধিকারী'),
              vs([
                for (final m in board.lead)
                  box(
                    vs([
                      Center(child: box(Center(child: avatar(str(m['name']), size: 56, s: 24, bg: C.solid, c: Colors.white)), w: 64, h: 64, r: 99, bg: C.brandA(.12))),
                      gapH(8),
                      T(str(m['name']), s: 18, lh: 24.75, w: 700, align: TextAlign.center),
                      gapH(4),
                      Center(child: box(T(str(m['post']), s: 13.5, w: 600, c: tone('amber', 700, 300)), bg: tw('amber', 400, .15), r: 99, p: pd(12, 2))),
                    ]),
                    bd: C.line,
                    r: 16,
                    p: pd(20, 16),
                    grad: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.brandA(.06), C.brandA(0)]),
                  ),
              ], gap: 16),
            ],
            if (board.advisers.isNotEmpty) ...[heading('উপদেষ্টামণ্ডলী'), names(board.advisers)],
            if (board.rest.isNotEmpty) ...[heading(board.lead.isNotEmpty || board.advisers.isNotEmpty ? 'কার্যনির্বাহী সদস্যবৃন্দ' : 'কমিটির সদস্যবৃন্দ'), names(board.rest)],
            gapH(40),
            T('সকলের সহযোগিতায় সফল হোক $title।', s: 13.5, c: C.muted, align: TextAlign.center),
          ]),
        ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 24,
      clip: true,
      shadow: shadowSm,
    );
  }
}
