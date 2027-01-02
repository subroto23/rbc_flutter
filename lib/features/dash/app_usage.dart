import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';

/// সুপার অ্যাডমিন: কতজন অ্যাপ ব্যবহার করছেন। সার্ভার গোনে; একজন যত ফোনেই চালান, একবারই ধরা হয়।
class AppUsageTab extends StatefulWidget {
  const AppUsageTab({super.key});

  @override
  State<AppUsageTab> createState() => _AppUsageTabState();
}

class _AppUsageTabState extends State<AppUsageTab> {
  J? _d;
  Object? _error;

  /// গ্রাফে ছোঁয়া দিন; না ছুঁলে আজ
  int? _at;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = mapOf(await call('GET', '/api/v1/app-usage'));
      if (mounted) {
        setState(() {
          _d = d;
          _error = null;
          _at = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  String _people(Object? n) => '${bn(n)} জন';

  Widget _chart(List<J> days) {
    final i = (_at ?? days.length - 1).clamp(0, days.length - 1), cur = days[i];
    final most = days.fold<num>(1, (m, d) => math.max(m, numOf(d['n'])));
    return panel(
      vs([
        hs([ex(T('গত ৩০ দিন', w: 600)), T('${dateBn(cur['day'])}: ', s: 13, c: C.muted), T(_people(cur['n']), s: 13, w: 700)]),
        LayoutBuilder(builder: (_, size) {
          void pick(Offset p) => setState(() => _at = (p.dx / size.maxWidth * days.length).floor().clamp(0, days.length - 1));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (e) => pick(e.localPosition),
            onHorizontalDragUpdate: (e) => pick(e.localPosition),
            child: Container(
              height: 140,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final (k, d) in days.indexed)
                  ex(Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: numOf(d['n']) == 0 ? 0 : math.max(4.0, numOf(d['n']) / most * 138),
                    decoration: BoxDecoration(color: C.brandA(k == i ? 1 : .5), borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
                  )),
              ]),
            ),
          );
        }),
        hs([ex(T(dateBn(days.first['day']), s: 12, c: C.muted)), T('আজ', s: 12, c: C.muted)]),
      ], gap: 10),
      p: pa(16),
    );
  }

  List<Widget> _body(J d) {
    if (numOf(d['total']) == 0) return const [Nothing('এখনো কেউ গোনা হয়নি', text: 'কেউ অ্যাপ খুললেই এখানে সংখ্যা দেখা যাবে।')];
    final days = maps(d['days']);
    return [
      grid([
        statTile('আজ', _people(d['today'])),
        statTile('গত ৭ দিনে', _people(d['week'])),
        statTile('গত ৩০ দিনে', _people(d['month'])),
        statTile('এ পর্যন্ত মোট', _people(d['total'])),
      ], gap: 10),
      gapH(14),
      if (days.isNotEmpty) ...[_chart(days), gapH(14)],
      panel(
        vs([
          T('কোন ভার্সনে কতজন', w: 600),
          T('গত ৩০ দিনে যাঁরা খুলেছেন', s: 12, c: C.muted),
          gapH(6),
          divided([
            for (final v in maps(d['versions']))
              Padding(padding: pd(0, 10), child: hs([ex(T(truthy(v['version']) ? bnDigits(v['version']) : '২.১৯ বা তার আগের', s: 14)), T(_people(v['n']), s: 14, w: 700)])),
          ]),
        ]),
        p: pa(16),
      ),
      gapH(14),
      T('গোনা শুরু হয়েছে ${dateBn(d['since'])} থেকে; তার আগের হিসাব নেই। ওয়েবসাইট ও অ্যাপ মিলিয়ে মোট অ্যাকাউন্ট ${bn(d['accounts'])}টি।', s: 13, lh: 20, c: C.muted),
    ];
  }

  @override
  Widget build(BuildContext context) => DashBody(onRefresh: _load, children: [
        const Head('অ্যাপ ব্যবহারকারী', sub: 'কতজন অ্যাপ খুলেছেন। একজন দুই ফোনে চালালেও একবারই গোনা হয়।'),
        if (_error != null) loadFailed(_error!, () => unawaited(_load())) else if (_d == null) const Loading(rows: 3) else ..._body(_d!),
      ]);
}
