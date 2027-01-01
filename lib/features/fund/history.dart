import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

const _money = {'amount', 'budget', 'unitPrice', 'openingBalance'};

String _fmt(Object? field, Object? v) {
  if (v == null || v == '') return '—';
  if (_money.contains(field)) return taka(v);
  return historyValue['$v'] ?? '$v';
}

/// কে, কখন, কী বদলেছেন: আগে → পরে।
class History extends StatelessWidget {
  const History(this.items, {super.key});

  final Object? items;

  @override
  Widget build(BuildContext context) {
    final list = maps(items).reversed.toList();
    if (list.isEmpty) return T('কোনো ইতিহাস নেই।', s: 14, c: C.muted);
    return Padding(
      padding: po(l: 8),
      child: box(
        vs([
          for (var i = 0; i < list.length; i++)
            Padding(
              padding: po(b: i == list.length - 1 ? 0 : 16),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: -30,
                    top: 1,
                    child: box(null, w: 18, h: 18, r: 9, bd: C.surface, bw: 3, bg: switch (list[i]['action']) {
                      'reject' || 'remove' || 'delete' || 'hide' => tw('rose', 500),
                      'update' => tw('amber', 500),
                      _ => tw('emerald', 500),
                    }),
                  ),
                  _row(list[i]),
                ],
              ),
            ),
        ]),
        border: Border(left: BorderSide(color: C.line, width: 2)),
        p: po(l: 20),
      ),
    );
  }

  Widget _row(J h) {
    final by = mapOf(h['by']);
    final name = [by['name'], by['email'], 'অজানা'].firstWhere(truthy);
    final changes = maps(h['changes']);
    return vs([
      TR([b('$name'), sp(' ${historyAction[h['action']] ?? h['action']}')], s: 14),
      T(dateBn(h['at'], Df.dmyt), s: 12, c: C.muted),
      if (changes.isNotEmpty)
        box(
          vs([
            for (final c in changes)
              TR([
                sp('${c['label']}: ', c: C.muted),
                sp(_fmt(c['field'], c['from']), c: tw('rose', 600, .8), deco: TextDecoration.lineThrough),
                sp(' → '),
                b(_fmt(c['field'], c['to']), c: tone('emerald')),
              ], s: 13),
          ], gap: 4),
          mg: po(t: 6),
          bg: C.lineA(.35),
          r: 12,
          p: pa(10),
        ),
      if (truthy(h['note'])) Padding(padding: po(t: 4), child: T('কারণ: ${h['note']}', s: 13)),
    ]);
  }
}
