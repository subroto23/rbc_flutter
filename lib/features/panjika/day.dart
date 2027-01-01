import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';

/// এক দিনের পুরো পঞ্জিকা
class DayCard extends StatelessWidget {
  const DayCard(this.at, {super.key, this.head = true, this.r = 0});

  final Ref at;
  final bool head;
  final double r;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), x = a.day(at), names = a.events(x), gold = a.highlights(at), rows = a.detail(at);
    Widget label(String t) => Padding(padding: po(l: 16, r: 16, t: 6, b: 2), child: K(t, s: 13.5, c: P.brand));
    Widget spans(List<(String, String, bool)> all) => Padding(
          padding: po(l: 16, r: 16, t: 4, b: 14),
          child: vs([
            for (var i = 0; i < all.length; i += 2)
              IntrinsicHeight(
                child: hs([
                  for (final j in [i, i + 1])
                    ex(j >= all.length
                        ? const SizedBox()
                        : box(
                            vs([K(all[j].$1, s: 14, c: all[j].$3 ? P.good : P.ink), K(all[j].$2, s: 14, c: all[j].$3 ? P.good : P.ink)], x: left),
                            bg: all[j].$3 ? const Color(0xFFF3FAF5) : null,
                            bd: all[j].$3 ? const Color(0xFFBBE5C8) : P.line,
                            p: pd(9, 6),
                          )),
                ], gap: 6, x: CrossAxisAlignment.stretch),
              ),
          ], gap: 6),
        );
    return box(
      vs([
        if (head)
          box(
            vs([
              K('${a.b(x, at.by)}, ${weekDays[x.wd]}', s: 21, lh: 26.3, c: P.brand),
              gapH(2),
              K(a.g(x), s: 14.5, c: P.muted),
              if (names.isNotEmpty) ...[gapH(8), wr([for (final e in names) K(e.name, s: 15)], gap: 14, run: 2)],
            ], x: left),
            border: const Border(bottom: BorderSide(color: P.brand, width: 2)),
            p: pd(16, 14),
          ),
        if (gold.isNotEmpty) kvGold(gold),
        kv(rows.take(4).toList(), first: !head && gold.isEmpty),
        kv(rows.skip(4).toList(), first: false),
        label('নবগ্রহের অবস্থান (নিরয়ন)'),
        kv(a.grahas(at)),
        label('হোরা (দিন ও রাত)'),
        spans([for (final (n, t) in a.horas(at)) (n, t, false)]),
        label('লগ্ন'),
        spans(a.lagnas(at)),
      ]),
      bg: Colors.white,
      bd: P.faint,
      r: r,
      clip: r > 0,
    );
  }
}

Future<void> openDay(BuildContext context, Ref at) => openPanel(context, (_) => DayCard(at));

/// তালিকার এক সারি
class EventRow extends StatelessWidget {
  const EventRow(this.it, {super.key, this.next = false, this.plain = false, this.big = false, this.line = true, this.onTap});

  final Item it;

  /// সামনের প্রথমটি আলাদা রঙে
  final bool next;

  /// হোমের "আসন্ন": চলে যাওয়ার দাগ বা আলাদা রং নেই
  final bool plain;

  /// মাসের তালিকায় একটু বড় লেখা
  final bool big;
  final bool line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final a = Pan.of(context), x = it.day, past = !plain && a.isPast(x), dim = past ? P.faint : null;
    const cut = TextDecoration.lineThrough;
    final row = box(
      hs([
        box(
          Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            K(bnNum(x.bd), s: 20, lh: 22, c: dim ?? P.brand, deco: past ? cut : null),
            K(bMonths[x.bm], s: 11.5, lh: 12.7, c: dim ?? P.rel),
          ]),
          w: 48,
          h: 52,
          r: 12,
          bg: past ? const Color(0xFFF3F1EE) : const Color(0xFFF7F1EA),
        ),
        ex(vs([
          hs([
            box(null, w: 4, h: 16, r: 2, bg: P.kind(it.kind), mg: po(t: 4)),
            ex(K(it.title, s: big ? 16 : 15, lh: big ? 21.6 : 20.3, deco: past ? cut : null)),
          ], gap: 8, x: top),
          gapH(1),
          K(it.meta, s: 12.5, c: dim ?? P.meta),
          if (it.extra.isNotEmpty) ...[gapH(2), K(it.extra, s: 12.5, c: big ? const Color(0xFF57534E) : dim ?? P.good)],
        ])),
        if (next)
          box(K('${a.isToday(x) ? '' : 'আসন্ন · '}${a.rel(x)}', s: 11, lh: 14.3, c: Colors.white), bg: P.brand, r: 99, p: pd(8, 3))
        else
          K(a.rel(x), s: 11.5, lh: 14.9, c: dim ?? P.rel),
      ], gap: 11),
      bg: next ? (big ? const Color(0xFFFAF6EF) : const Color(0xFFFFF9EF)) : null,
      p: pd(12, 11),
    );
    final body = next ? Stack(children: [row, const Positioned(left: 0, top: 0, bottom: 0, width: 3, child: ColoredBox(color: P.brand))]) : row;
    return Tap(
      label: '${it.title}, ${it.meta}',
      onTap: onTap ?? () => openDay(context, it.ref),
      child: DecoratedBox(
        decoration: BoxDecoration(border: line ? topLine(P.row) : null),
        child: past ? Opacity(opacity: .6, child: body) : body,
      ),
    );
  }
}
