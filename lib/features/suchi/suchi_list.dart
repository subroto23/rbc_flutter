import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_data.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_page.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

/// খোলা কর্মসূচির তালিকা; একটি হলে সরাসরি সেটিই।
class SuchiListPage extends StatefulWidget {
  const SuchiListPage({super.key});

  @override
  State<SuchiListPage> createState() => _SuchiListPageState();
}

class _SuchiListPageState extends State<SuchiListPage> {
  static List<J>? _cache;
  List<J>? _list = _cache;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await SuchiApi.list();
      _cache = v;
      if (mounted) {
        setState(() {
          _list = v;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list?.length == 1) return SuchiPage(id: idOf(list!.first), only: true);
    return WebFrame(child: Builder(builder: (context) => _page(context, list)));
  }

  Widget _page(BuildContext context, List<J>? list) {
    final rows = sortedPlans(list ?? const [], todayIso());
    return Column(children: [
      TopBar(title: 'অনুষ্ঠানের কর্মসূচি', subtitle: 'রূপসী বাংলা ক্লাব', onBack: () => Navigator.maybePop(context)),
      ex(PullRefresh(
        onRefresh: _load,
        color: C.brand,
        child: ListView(
          padding: po(l: 16, r: 16, t: 20, b: 80 + MediaQuery.paddingOf(context).bottom),
          children: [
            SuchiHero(
              vs([
                heroBadge('রূপসী বাংলা ক্লাব'),
                gapH(16),
                const T('অনুষ্ঠানের কর্মসূচি', s: 32, lh: 40, w: 700, c: Colors.white),
                gapH(12),
                T('গ্রামের পূজা-পার্বণ ও অনুষ্ঠানের দিনভিত্তিক সূচি, কাউন্টডাউন, কে কখন দায়িত্বে আর আয়োজক কমিটি, সব এক জায়গায়।', s: 15.5, lh: 28, c: Colors.white.withValues(alpha: .8)),
                if (rows.isNotEmpty) ...[
                  gapH(32),
                  grid([
                    for (final (l, n) in [('মোট', rows.length), ('চলছে', rows.where((r) => r.$2.running).length), ('আসছে', rows.where((r) => r.$2.soon).length)])
                      box(
                        vs([T(bn(n), s: 30, w: 700, c: Colors.white, align: TextAlign.center), gapH(2), T(l, s: 12.5, c: Colors.white.withValues(alpha: .75), align: TextAlign.center)]),
                        bg: Colors.white.withValues(alpha: .1),
                        bd: Colors.white.withValues(alpha: .2),
                        r: 16,
                        p: pd(8, 12),
                      ),
                  ], cols: 3),
                ],
              ], x: left),
              p: pd(24, 40),
            ),
            gapH(32),
            if (list == null && _error != null)
              Dashed(
                r: 24,
                p: pd(16, 40),
                child: vs([
                  T(errText(_error!), s: 15, c: C.muted, align: TextAlign.center),
                  gapH(14),
                  Center(
                    child: Btn.soft('আবার চেষ্টা', onTap: () {
                      setState(() => _error = null);
                      _load();
                    }),
                  ),
                ]),
              )
            else if (list == null)
              vs([for (var i = 0; i < 3; i++) const Skel(h: 160, r: 24)], gap: 16)
            else if (rows.isEmpty)
              _empty()
            else
              vs([for (final (e, s) in rows) _card(e, s)], gap: 16),
          ],
        ),
      )),
    ]);
  }

  Widget _card(J e, Span s) => Opacity(
        opacity: s.over ? .8 : 1,
        child: Tap(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SuchiPage(id: idOf(e)))),
          child: box(
            vs([
              hs([
                box(
                  vs([
                    box(T(s.start.isEmpty ? 'তারিখ' : dateBn(s.start).split(' ').last, s: 11.5, w: 600, c: Colors.white, align: TextAlign.center), bg: C.solid, p: pd(0, 2)),
                    Padding(padding: pd(0, 6), child: T(s.start.isEmpty ? '—' : dateBn(s.start).split(' ').first, s: 24, lh: 24, w: 700, align: TextAlign.center)),
                  ]),
                  w: 64,
                  bd: C.line,
                  r: 16,
                  clip: true,
                ),
                ex(vs([
                  T(str(e['title']), s: 17, lh: 23.4, w: 700, max: 2),
                  if (truthy(e['place'])) Padding(padding: po(t: 4), child: hs([Ic('pin', size: 13, c: C.muted), ex(T(str(e['place']), s: 13.5, c: C.muted, max: 1))], gap: 4)),
                ])),
              ], gap: 16, x: top),
              gapH(20),
              hs([
                ex(T(rangeText(s), s: 13, c: C.muted)),
                if (s.running)
                  box(hs([PulseDot(size: 6, c: tw('emerald', 500)), T('চলছে', s: 12.5, w: 600, c: tone('emerald', 700, 300))], gap: 6, min: true), bg: tw('emerald', 500, .12), r: 99, p: pd(10, 2)),
                if (s.soon) box(T(s.daysLeft <= 1 ? 'আগামীকাল' : '${bn(s.daysLeft)} দিন বাকি', s: 12.5, w: 600, c: C.brand), bg: C.brandA(.1), r: 99, p: pd(10, 2)),
                if (s.over) box(T('শেষ', s: 12.5, c: C.muted), bg: C.lineA(.6), r: 99, p: pd(10, 2)),
              ], gap: 8),
            ]),
            bg: C.surface,
            bd: s.running ? tw('emerald', 400, .6) : C.line,
            r: 24,
            p: pa(20),
          ),
        ),
      );

  Widget _empty() => box(
        vs([
          SizedBox(
            height: 144,
            child: Center(
              child: SizedBox.square(
                dimension: 144,
                child: Stack(clipBehavior: Clip.none, children: [
                  Positioned.fill(child: Transform.rotate(angle: .105, child: box(null, bg: C.brandA(.08), r: 32))),
                  Positioned.fill(child: box(Center(child: Ic('calendar', size: 56, c: C.brand)), bg: C.surface, bd: C.line, r: 32, shadow: shadowSm)),
                  Positioned(right: -8, top: -8, child: box(const Center(child: Ic('clock', size: 18, c: Color(0xFF3B2A00))), w: 40, h: 40, r: 99, bg: tw('amber', 400), shadow: shadowSm)),
                ]),
              ),
            ),
          ),
          gapH(32),
          const T('এই মুহূর্তে কোনো কর্মসূচি প্রকাশিত নেই', s: 24, w: 700, align: TextAlign.center),
          gapH(8),
          T('আয়োজক কমিটি কর্মসূচি প্রকাশ করলে এখানেই দেখা যাবে: কোন দিন কী অনুষ্ঠান, কখন শুরু, কে দায়িত্বে, আর কমিটির তালিকা।', s: 15.5, lh: 28, c: C.muted, align: TextAlign.center),
          gapH(24),
          for (final (ic, t, s) in const [('clock', 'কাউন্টডাউন', 'শুরু হতে কত বাকি'), ('users', 'দায়িত্ব', 'কে কখন কোথায়'), ('heart', 'কমিটি', 'আয়োজক ও সদস্যরা')])
            box(
              hs([iconBox(ic, size: 40, bg: C.brandA(.1), c: C.brand), ex(vs([T(t, s: 14.5, w: 700), T(s, s: 12.5, c: C.muted)]))], gap: 12),
              bg: C.lineA(.35),
              r: 16,
              p: pd(16, 12),
              mg: po(b: 12),
            ),
          gapH(12),
          Center(child: Btn.soft('← ফিরে যান', onTap: () => Navigator.maybePop(context))),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 24,
        p: pd(24, 48),
      );
}
