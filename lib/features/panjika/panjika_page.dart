import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/features/panjika/content.dart';
import 'package:rbc_flutter_professional/features/panjika/download.dart';
import 'package:rbc_flutter_professional/features/panjika/feed.dart';
import 'package:rbc_flutter_professional/features/panjika/home.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';
import 'package:rbc_flutter_professional/features/panjika/month.dart';
import 'package:rbc_flutter_professional/features/panjika/tools.dart';

const _vratBar = [('vrat', 'ব্রত'), ('mrita', 'মৃতে দোষ'), ('nishi', 'পূর্ণিমা নিশি'), ('shraddha', 'শ্রাদ্ধ'), ('muslim', 'মুসলিম পর্ব')];
const _goodBar = [('marriage', 'বিবাহ'), ('anna', 'অন্নপ্রাশন'), ('griha', 'গৃহপ্রবেশ'), ('upa', 'উপনয়ন')];
const _tabs = [('home', 'হোম'), ('cal', 'ক্যালেন্ডার'), ('puja', 'পার্বণ'), ('ekadashi', 'একাদশী'), ('menu', 'মেনু')];

/// নেটিভ পঞ্জিকা "দিনক্ষণ": ওয়েবের মোবাইল পাতার মতোই; সব হিসাব ফোনে, ইন্টারনেট লাগে না।
class PanjikaPage extends StatefulWidget {
  const PanjikaPage({super.key, this.tab = 'home', this.almanac});

  final String tab;

  /// পরীক্ষার জন্য নির্দিষ্ট দিন
  final Almanac? almanac;

  @override
  State<PanjikaPage> createState() => _PanjikaPageState();
}

class _PanjikaPageState extends State<PanjikaPage> {
  final _frame = GlobalKey<ScaffoldState>(), _pair = Pair();
  late final Almanac a = widget.almanac ?? Almanac();
  late String tab = pageTitles.containsKey(widget.tab) ? widget.tab : 'home';

  @override
  void initState() {
    super.initState();
    if (widget.almanac == null) unawaited(a.load());
  }

  @override
  void dispose() {
    if (widget.almanac == null) {
      a.dispose();
      // জায়গা বা নিয়ম বদলে থাকলে প্রতিদিনের খবরও সেই অনুযায়ী
      unawaited(PanjikaNotify.instance.refresh().catchError((Object e) => debugPrint('panjika notify: $e')));
    }
    super.dispose();
  }

  void _go(String t) {
    _frame.currentState?.closeDrawer();
    if (t == 'club') {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    if (t == 'bell') t = 'settings';
    if (t != tab) setState(() => tab = t);
  }

  Widget get _body {
    final bar = [_vratBar, _goodBar].where((b) => b.any((x) => x.$1 == tab)).firstOrNull;
    final feed = Feed(tab, key: ValueKey((tab, a.place.name, a.rule, tab == 'ekadashi' ? a.ekMode : '', tab == 'shubh' ? a.shubh : '', a.todayKey)));
    return switch (tab) {
      'home' => const HomeTab(),
      'cal' => const MonthTab(),
      'panch' => const PanchTab(),
      'rashi' => const RashiTab(),
      'day' => const DayTab(),
      'age' => const AgeTab(),
      'tools' => const ConvertTab(),
      'jotok' => const PairTab(),
      'download' => const DownloadTab(),
      'settings' => const SettingsTab(),
      'ekadashi' => Column(children: [
          box(
            vs([
              Seg(value: a.ekMode, options: ekTabs, scroll: true, onChange: a.setEk),
              gapH(10),
              Padding(padding: pd(2), child: K(ekNotes[a.ekMode]!, s: 14, lh: 22.4, c: P.muted)),
            ]),
            p: po(l: 12, r: 12, t: 12, b: 10),
          ),
          ex(feed),
        ]),
      'shubh' => Column(children: [
          SubBar(
            value: a.shubh,
            options: [for (final MapEntry(:key, :value) in goodWorks.entries) (key, value.$1)],
            onChange: a.setShubh,
            trail: Tap(
              label: 'সব শুভ কর্ম দেখুন',
              onTap: _pickWork,
              child: box(
                hs([const PIcon('all', size: 17, c: Color(0xFF5A514B)), K('সব ${bnNum(goodWorks.length)}', s: 13.5, c: const Color(0xFF5A514B))], gap: 6, min: true),
                border: const Border(left: BorderSide(color: Color(0x143C190F))),
                p: pd(12, 8),
              ),
            ),
          ),
          ex(feed),
        ]),
      _ => bar == null ? feed : Column(children: [SubBar(value: tab, options: bar, onChange: _go), ex(feed)]),
    };
  }

  void _pickWork() {
    final works = goodWorks.entries.toList();
    openPanel(_inner.currentContext!, (sheet) {
      Widget one(int i) {
        final on = works[i].key == a.shubh;
        return Tap(
          onTap: () {
            Navigator.pop(sheet);
            a.setShubh(works[i].key);
          },
          child: box(K(works[i].value.$1, s: 15, c: on ? Colors.white : P.ink, align: TextAlign.center), bg: on ? P.brand : Colors.white, bd: on ? P.brand : P.line, r: 10, p: pd(10, 12)),
        );
      }

      return vs([
        Padding(
          padding: po(l: 2, r: 2, b: 14),
          child: vs([const K('শুভ কর্ম নির্বাচন করুন', s: 18), const K('কোন কাজের শুভ দিন দেখতে চান, তা নির্বাচন করুন', s: 13.5, c: P.muted)], gap: 2),
        ),
        for (var i = 0; i < works.length; i += 2) Padding(padding: po(b: 8), child: hs([ex(one(i)), ex(i + 1 < works.length ? one(i + 1) : const SizedBox())], gap: 8)),
      ]);
    });
  }

  final _inner = GlobalKey();

  @override
  Widget build(BuildContext context) => Pan(
        almanac: a,
        go: _go,
        pair: _pair,
        child: ListenableBuilder(
          listenable: a,
          builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.white, systemNavigationBarIconBrightness: Brightness.dark),
            child: PopScope(
              // ভেতরের পাতা থেকে Back দিলে পঞ্জিকার হোমে
              canPop: tab == 'home' || tab == widget.tab,
              onPopInvokedWithResult: (did, _) {
                if (!did) _go('home');
              },
              child: Scaffold(
                key: _frame,
                backgroundColor: P.bg,
                drawerScrimColor: const Color(0x73000000),
                drawer: _Menu(tab: tab),
                body: Column(key: _inner, children: [_top(), ex(MediaQuery.removePadding(context: context, removeTop: true, removeBottom: true, child: _body)), _bottom()]),
              ),
            ),
          ),
        ),
      );

  Widget _top() {
    final safe = MediaQuery.paddingOf(context).top;
    if (tab != 'home') {
      return box(
        SizedBox(
          height: 56,
          child: hs([
            Tap(
              label: 'পিছনে যান',
              onTap: () => tab == widget.tab && Navigator.of(context).canPop() ? Navigator.of(context).pop() : _go('home'),
              child: const SizedBox(width: 42, height: 42, child: Center(child: PIcon('back', size: 24, c: Colors.white, stroke: 2.2))),
            ),
            ex(K(pageTitles[tab] ?? '', s: 19, c: Colors.white, max: 1)),
          ], gap: 6),
        ),
        bg: P.brand,
        p: po(l: 4, r: 12, t: safe),
      );
    }
    final x = a.day(a.today), names = a.events(x);
    Widget sun(String icon, String label, double t) => hs([PIcon(icon, size: 15, c: const Color(0xFFF2C46D), stroke: 2), K(label, s: 12, lh: 13.2, c: const Color(0xFFF0CACA)), K(a.clockOnly(t), s: 14, c: Colors.white)], gap: 5, min: true);
    Widget bar(double h) => box(null, w: 1, h: h, bg: Colors.white.withValues(alpha: .28), mg: pd(7));
    return box(
      vs([
        hs([
          ex(Row(children: [
            if (Navigator.of(context).canPop())
              Tap(label: 'অ্যাপে ফিরুন', onTap: () => Navigator.of(context).pop(), child: const SizedBox(width: 32, height: 42, child: Center(child: PIcon('back', size: 24, c: Colors.white, stroke: 2.2)))),
            const Brand(size: 32),
          ])),
          Tap(
            label: 'লোকেশন বদলান (সেটিংস)',
            onTap: () => _go('settings'),
            child: box(hs([const PIcon('pin', size: 16, c: Colors.white, stroke: 2), K(a.place.name, s: 14.5, c: Colors.white)], gap: 6, min: true), bg: Colors.white.withValues(alpha: .14), r: 99, p: po(l: 9, r: 12, t: 6, b: 6)),
          ),
        ], gap: 10),
        gapH(8),
        hs([
          ex(vs([
            K('*${bnNum(x.bd)} ${bMonths[x.bm]} ${bnNum(a.today.by)}*, ${weekDays[x.wd]}', s: 16, c: Colors.white, boldC: Colors.white),
            gapH(1),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [K(a.g(x), s: 13, c: const Color(0xFFF3D6D6)), bar(11), K('${tithiName(x.ti)}, ${paksha(x.ti)}', s: 13, c: const Color(0xFFF3D6D6))]),
          ])),
          vs([sun('rise', 'উদয়', x.sr), sun('set', 'অস্ত', x.ss)], gap: 2, x: CrossAxisAlignment.end),
        ], gap: 10),
        if (a.abroad) Padding(padding: po(t: 4), child: K(a.zoneLabel, s: 12.5, c: const Color(0xFFF3D6D6))),
        if (names.isNotEmpty)
          Padding(
            padding: po(t: 4),
            child: hs([box(null, w: 6, h: 6, r: 3, bg: P.gold, mg: po(t: 7)), ex(K(names.map((e) => e.name).join(' · '), s: 13, c: P.gold))], gap: 7, x: top),
          ),
      ]),
      bg: P.brand,
      p: po(l: 12, r: 12, t: safe + 8, b: 10),
    );
  }

  Widget _bottom() => box(
        hs([
          for (final (k, n) in _tabs)
            if (k == tab || k == 'menu' && !_tabs.any((t) => t.$1 == tab) && tab != 'settings' && tab != 'download' case final on)
              ex(Tap(
                label: n,
                onTap: () => k == 'menu' ? _frame.currentState?.openDrawer() : _go(k),
                child: Padding(
                  padding: po(t: 6, b: 4),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 56,
                      height: 30,
                      decoration: BoxDecoration(color: on ? const Color(0xFFF5E2DD) : const Color(0x00F5E2DD), borderRadius: BorderRadius.circular(99)),
                      child: Center(child: PIcon(k, size: 24, c: on ? P.brand : const Color(0xFF6F6660))),
                    ),
                    gapH(3),
                    K(n, s: 11.5, c: on ? P.brand : const Color(0xFF6F6660), max: 1),
                  ]),
                ),
              )),
        ]),
        bg: Colors.white,
        border: topLine(const Color(0xFFEEE7E2)),
        shadow: const [BoxShadow(color: Color(0x0F3C190F), offset: Offset(0, -4), blurRadius: 16)],
        p: po(l: 2, r: 2, t: 4, b: 4 + MediaQuery.viewPaddingOf(context).bottom),
      );
}

/// দিনক্ষণের লোগো ও নাম
class Brand extends StatelessWidget {
  const Brand({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => hs([
        ClipRRect(borderRadius: BorderRadius.circular(10), child: PIcon('logo', size: size)),
        vs([const K('দিনক্ষণ', s: 20, lh: 20, c: Colors.white, track: .3), gapH(4), const K('বাংলা পঞ্জিকা', s: 10, lh: 10, c: Color(0xFFF5C46B), track: 1.2)], x: left),
      ], gap: 10, min: true);
}

/// বাঁ পাশের মেনু
class _Menu extends StatelessWidget {
  const _Menu({required this.tab});

  final String tab;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), go = Pan.at(context).go, x = a.day(a.today), safe = MediaQuery.viewPaddingOf(context);
    return Drawer(
      width: (MediaQuery.sizeOf(context).width * .88).clamp(0, 330),
      backgroundColor: const Color(0xFFF4F1EC),
      shape: const RoundedRectangleBorder(),
      child: Column(children: [
        box(
          hs([
            ex(vs([
              Tap(label: 'পঞ্জিকার হোম', onTap: () => go('home'), child: const Brand(size: 34)),
              gapH(15),
              K('আজ ${bnNum(x.bd)} ${bMonths[x.bm]} ${bnNum(a.today.by)}, ${weekDays[x.wd]}', s: 13.5, c: const Color(0xFFF6D9D9)),
            ], x: left)),
            Tap(
              label: 'মেনু বন্ধ করুন',
              onTap: () => Navigator.of(context).pop(),
              child: box(const Center(child: Icon(Icons.close, size: 18, color: Colors.white)), w: 34, h: 34, r: 17, bg: Colors.white.withValues(alpha: .15)),
            ),
          ], x: top),
          bg: P.brand,
          p: po(l: 16, r: 16, t: 14 + safe.top, b: 18),
        ),
        ex(ListView(padding: po(b: 16 + safe.bottom), children: [
          for (final (name, items) in drawerGroups) ...[
            Padding(padding: po(l: 20, r: 20, t: 18, b: 6), child: K(name, s: 13, c: const Color(0xFF7A726B))),
            box(
              vs([
                for (final (i, (t, n, d)) in items.indexed)
                  Tap(
                    label: n,
                    onTap: () => go(t),
                    child: box(
                      hs([
                        box(Center(child: PIcon(t, size: 21)), w: 38, h: 38, r: 10, bg: const Color(0xFFF6EFE9)),
                        ex(vs([K(n, lh: 20.1, c: t == tab ? P.brand : P.ink), K(d, s: 12.5, lh: 16.9, c: P.muted)])),
                        const K('›', s: 24, lh: 24, c: Color(0xFFB5ACA3)),
                      ], gap: 12),
                      border: i == 0 ? null : topLine(P.row),
                      p: pd(12, 11),
                    ),
                  ),
              ]),
              bg: Colors.white,
              bd: const Color(0xFFEBE5DE),
              r: 14,
              mg: pd(12),
              clip: true,
            ),
          ],
          Padding(padding: po(l: 14, r: 14, t: 18, b: 22), child: const Maker()),
        ])),
      ]),
    );
  }
}
