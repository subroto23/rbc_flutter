import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/panjika/content.dart';
import 'package:rbc_flutter_professional/features/panjika/download.dart';
import 'package:rbc_flutter_professional/features/panjika/feed.dart';
import 'package:rbc_flutter_professional/features/panjika/home.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';
import 'package:rbc_flutter_professional/features/panjika/month.dart';
import 'package:rbc_flutter_professional/features/panjika/tools.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/ui/bars.dart';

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
  final _pair = Pair();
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
                hs([PIcon('all', size: 17, c: lit(0xFF5A514B)), K('সব ${bnNum(goodWorks.length)}', s: 13.5, c: lit(0xFF5A514B))], gap: 6, min: true),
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
          child: box(K(works[i].value.$1, s: 15, c: on ? Colors.white : P.ink, align: TextAlign.center), bg: on ? P.fill : P.card, bd: on ? P.brand : P.line, r: 10, p: pd(10, 12)),
        );
      }

      return vs([
        Padding(
          padding: po(l: 2, r: 2, b: 14),
          child: vs([const K('শুভ কর্ম নির্বাচন করুন', s: 18), K('কোন কাজের শুভ দিন দেখতে চান, তা নির্বাচন করুন', s: 13.5, c: P.muted)], gap: 2),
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
            value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: RbcColors.deep, systemNavigationBarIconBrightness: Brightness.light),
            child: PopScope(
              // ভেতরের পাতা থেকে Back দিলে পঞ্জিকার হোমে
              canPop: tab == 'home' || tab == widget.tab,
              onPopInvokedWithResult: (did, _) {
                if (!did) _go('home');
              },
              child: Scaffold(
                backgroundColor: P.bg,
                body: Column(key: _inner, children: [_top(), ex(MediaQuery.removePadding(context: context, removeTop: true, removeBottom: true, child: _body)), _bottom()]),
              ),
            ),
          ),
        ),
      );

  /// উপরের বার অ্যাপের সব পাতার মতোই; হোমে তার নিচে আজকের তারিখ ও সূর্যের সময়
  Widget _top() {
    final nav = Navigator.of(context);
    if (tab != 'home') return TopBar(title: pageTitles[tab] ?? '', subtitle: 'পঞ্জিকা', onBack: () => tab == widget.tab && nav.canPop() ? nav.pop() : _go('home'), menu: false);
    final x = a.day(a.today), names = a.events(x);
    Widget sun(String icon, String label, double t) => hs([PIcon(icon, size: 15, c: const Color(0xFFF2C46D), stroke: 2), K(label, s: 12, lh: 13.2, c: const Color(0xFFF0CACA)), K(a.clockOnly(t), s: 14, c: Colors.white)], gap: 5, min: true);
    Widget bar(double h) => box(null, w: 1, h: h, bg: Colors.white.withValues(alpha: .28), mg: pd(7));
    return vs([
      TopBar(title: 'পঞ্জিকা', onBack: nav.canPop() ? nav.pop : null, menu: false, right: [
          Tap(
            label: 'লোকেশন বদলান (সেটিংস)',
            onTap: () => _go('settings'),
            child: box(hs([const PIcon('pin', size: 16, c: Colors.white, stroke: 2), K(a.place.name, s: 14.5, c: Colors.white)], gap: 6, min: true), bg: Colors.white.withValues(alpha: .14), r: 99, p: po(l: 9, r: 12, t: 6, b: 6)),
          ),
        const SizedBox(width: 6),
      ]),
      box(
      vs([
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
        bg: RbcColors.deep,
        p: po(l: 14, r: 14, t: 2, b: 12),
      ),
    ]);
  }

  Widget _bottom() => BottomTabs([
        for (final (k, n) in _tabs)
          NavItem(k, '', n, () => k == 'menu' ? _menu() : _go(k), mark: k == 'menu' ? (c, size) => Icon(Icons.menu_rounded, size: size, color: c) : (c, size) => PIcon(k, size: size, c: c), active: k == tab),
      ]);

  void _menu() => openAppMenu(context, here: [
        for (final (name, items) in drawerGroups) (name, [for (final (t, n, _) in items) NavItem(t, '', n, () => _go(t), active: t == tab, mark: (c, size) => PIcon(t, size: size, c: c))]),
      ]);
}
