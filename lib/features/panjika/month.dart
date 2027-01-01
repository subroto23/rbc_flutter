import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/panjika/day.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';

/// মাসের ক্যালেন্ডার
class MonthTab extends StatefulWidget {
  const MonthTab({super.key});

  @override
  State<MonthTab> createState() => _MonthTabState();
}

class _MonthTabState extends State<MonthTab> {
  int? by;
  int bm = 0;
  Ref? sel;

  void _shift(Almanac a, int n) => setState(() {
        var k = by! * 12 + bm + n;
        k = k.clamp(a.minYear * 12, a.maxYear * 12 + 11);
        by = k ~/ 12;
        bm = k % 12;
      });

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context);
    if (by == null) {
      by = a.today.by;
      bm = a.day(a.today).bm;
    }
    final ds = a.year(by!), from = ds.indexWhere((x) => x.bm == bm), days = [for (final x in ds) if (x.bm == bm) x];
    final one = days.first, end = days.last;
    final cells = <Widget>[
      for (var i = 0; i < one.wd; i++) const SizedBox(height: 62),
      for (final (i, x) in days.indexed) _cell(a, x, (by: by!, i: from + i)),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox(height: 62));
    }
    Widget arrow(String label, String t, int n) => Tap(label: label, onTap: () => _shift(a, n), child: SizedBox(width: 41, height: 40, child: Center(child: K(t, s: 34, lh: 34, c: P.brand))));
    return ListView(
      padding: po(l: 12, r: 12, t: 10, b: 24),
      children: [
        hs([
          arrow('আগের মাস', '‹', -1),
          ex(vs([
            K('${bMonths[bm]} ${bnNum(by!)}', s: 21, lh: 25.2, c: P.brand, align: TextAlign.center),
            K('${gMonths[one.m - 1]}${one.y != end.y ? ' ${bnNum(one.y)}' : ''} – ${gMonths[end.m - 1]} ${bnNum(end.y)}', s: 12.5, c: P.muted, align: TextAlign.center),
          ])),
          arrow('পরের মাস', '›', 1),
        ]),
        hs([
          Tap(
            onTap: () => setState(() {
              by = a.today.by;
              bm = a.day(a.today).bm;
              sel = null;
            }),
            child: Padding(padding: pd(2, 2), child: K('আজকের মাস', s: 12.5, c: P.brand, deco: TextDecoration.underline)),
          ),
        ], m: MainAxisAlignment.end),
        GestureDetector(
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() > 200) _shift(a, v < 0 ? 1 : -1);
          },
          child: box(
            vs([
              hs([
                for (final (i, w) in weekDays.indexed)
                  ex(Padding(padding: po(t: 4, b: 6), child: K(w.replaceAll('বার', '').replaceAll('বৃহস্পতি', 'বৃহঃ'), s: 11.5, c: i == 0 ? P.brand : const Color(0xFF78716C), align: TextAlign.center))),
              ]),
              for (var i = 0; i < cells.length; i += 7) hs([for (final c in cells.sublist(i, i + 7)) ex(c)]),
            ]),
            bg: P.bg,
          ),
        ),
        _summary(a, sel ?? a.today),
        sub('এই মাসের অনুষ্ঠান'),
        MonthEvents(a.monthItems(by!, bm), key: ValueKey((by, bm)), onTap: _open),
      ],
    );
  }

  void _open(Ref r) {
    setState(() => sel = r);
    openDay(context, r);
  }

  Widget _cell(Almanac a, PDay x, Ref r) {
    final today = a.isToday(x), past = a.isPast(x), mark = a.moonMark(r);
    final fest = x.ev.any((e) => e.kind == 'puja' || e.kind == 'special'), ek = x.ev.any((e) => e.kind == 'ekadashi');
    final red = x.wd == 0 || fest;
    return Tap(
      label: '${a.b(x, r.by)}, ${a.g(x)}',
      onTap: () => _open(r),
      child: box(
        vs([
          Center(
            child: Stack(clipBehavior: Clip.none, children: [
              Opacity(
                opacity: past ? .45 : 1,
                child: box(
                  Center(child: K(bnNum(x.bd), s: today ? 17 : 19, lh: 22, c: today ? Colors.white : red ? P.brand : P.ink)),
                  w: 32,
                  h: 32,
                  r: 16,
                  bg: today ? P.brand : null,
                ),
              ),
              if (mark > 0)
                Positioned(
                  right: -7,
                  top: 1,
                  child: Opacity(
                    opacity: past ? .45 : 1,
                    child: box(null, w: 7, h: 7, r: 4, bg: mark == 14 ? Colors.white : const Color(0xFF57534E), bd: mark == 14 ? const Color(0xFFB7791F) : null, bw: 1.5),
                  ),
                ),
            ]),
          ),
          Opacity(
            opacity: past ? .6 : 1,
            child: K(tithiName(a.cellTithi(r)), s: 9, lh: 10.8, c: ek ? P.ink : fest ? P.brand : const Color(0xFF8A837D), align: TextAlign.center, track: -.2, max: 1),
          ),
        ]),
        h: 62,
        r: 10,
        bg: sel == r ? const Color(0xFFF1ECE5) : null,
        p: pd(0, 4),
      ),
    );
  }

  Widget _summary(Almanac a, Ref r) {
    final x = a.day(r), names = a.events(x);
    return Tap(
      label: 'দিনের বিস্তারিত দেখুন',
      onTap: () => openDay(context, r),
      child: card(
        hs([
          box(
            Column(children: [K(bnNum(x.bd), s: 30, lh: 34, c: P.brand), K(bMonths[x.bm], s: 13, c: const Color(0xFF78716C))]),
            border: const Border(right: BorderSide(color: Color(0xFFEEE7DF))),
            p: po(r: 12),
          ),
          ex(vs([
            K('${weekDays[x.wd]}, ${a.g(x)}'),
            K('${tithiName(x.ti)}, ${paksha(x.ti)} · ${nakshatras[x.nak]}', s: 13.5, c: const Color(0xFF78716C)),
            if (names.isNotEmpty) ...[gapH(2), K(names.map((e) => e.name).join(', '), s: 14, c: P.brand)],
            if (x.lagnas.isNotEmpty) K('বিবাহের লগ্ন আছে', s: 13.5, c: const Color(0xFF78716C)),
          ])),
          K('বিস্তারিত ›', s: 13, c: P.brand),
        ], gap: 14),
        r: 14,
        bd: const Color(0xFFE7E2DB),
        p: pd(14, 12),
        mg: po(t: 10),
      ),
    );
  }
}

/// এই মাসের অনুষ্ঠান: আলাদা করে সরানো যায়, শুরু হয় আজ ও সামনেরগুলো থেকে।
class MonthEvents extends StatefulWidget {
  const MonthEvents(this.items, {super.key, required this.onTap});

  final List<Item> items;
  final ValueChanged<Ref> onTap;

  @override
  State<MonthEvents> createState() => _MonthEventsState();
}

class _MonthEventsState extends State<MonthEvents> {
  final _scroll = ScrollController(), _past = GlobalKey();
  bool _cut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = _past.currentContext?.size?.height;
      if (mounted && h != null && _cut && _scroll.hasClients) _scroll.jumpTo(h.clamp(0, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), past = [for (final x in widget.items) if (a.isPast(x.day)) x], rest = widget.items.skip(past.length).toList();
    Widget row(Item x, bool line) => EventRow(x, big: true, next: a.isToday(x.day), line: line, onTap: () => widget.onTap(x.ref));
    final cut = _cut = past.isNotEmpty && rest.isNotEmpty;
    const edge = BorderSide(color: Color(0xFFE7E2DB));
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: (MediaQuery.sizeOf(context).height * .52).clamp(260, 520)),
      child: card(
        CustomScrollView(
          controller: _scroll,
          shrinkWrap: true,
          slivers: [
            SliverToBoxAdapter(child: KeyedSubtree(key: _past, child: vs([for (final (i, x) in past.indexed) row(x, i > 0)]))),
            // চলে যাওয়া আর সামনের মাঝের দাগ, ওপরে আটকে থাকে
            if (cut)
              PinnedHeaderSliver(
                child: box(
                  hs([ex(K('↑ চলে যাওয়া অনুষ্ঠান', s: 12.5, c: P.muted)), K('আজ ও সামনের অনুষ্ঠান ↓', s: 12.5, c: P.brand)]),
                  bg: const Color(0xFFF6F1EC),
                  border: const Border(top: edge, bottom: edge),
                  p: pd(14, 7),
                ),
              ),
            SliverToBoxAdapter(child: vs([for (final (i, x) in rest.indexed) row(x, cut || i > 0)])),
          ],
        ),
        r: 14,
        bd: const Color(0xFFE7E2DB),
      ),
    );
  }
}
