import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/// নামের মিল: বন্ধনী, দাগ ও বানানের ছোট তফাত বাদ দিয়ে
String nameKey(Object? name) {
  final raw = '${name ?? ''}'.toLowerCase().trim();
  final k = raw.replaceAll(RegExp(r'\([^)]*\)'), ' ').replaceAll('চাউল', 'চাল').replaceAll('ডাউল', 'ডাল').replaceAll(RegExp(r'[\s\-–,.।/]+'), ' ').trim();
  return k.isEmpty ? raw : k;
}

/// "১৮০ আঁটি" → (180, "আঁটি")
(num?, String) splitQty(String text) {
  final m = RegExp(r'^([০-৯0-9.]+)\s*(.*)$').firstMatch(text.trim());
  final n = m == null ? null : num.tryParse(enDigits(m[1]));
  return n == null ? (null, '') : (n, m![2]!.trim());
}

typedef _Line = ({String name, String qty, J? c, bool inFund});
typedef _Group = ({String name, List<_Line> items});

/// তৈরি তালিকা (পূজা, বনভোজন, খেলাধুলা …): কাগজের মতো দেখা, ছবি/PDF/প্রিন্ট, আর এক চাপে পুরোটা ফর্দে যোগ।
/// ফর্দে জিনিসটি তৈরি ফর্দের নাম ও দলেই বসে, যাতে একই জিনিস দুই নামে না থাকে।
class ReadyLists extends StatefulWidget {
  const ReadyLists({super.key, required this.id, required this.items, required this.canWrite, required this.onClose, required this.onSaved});

  final String id;
  final List<J> items;
  final bool canWrite;
  final VoidCallback onClose;
  final Future<void> Function() onSaved;

  @override
  State<ReadyLists> createState() => _ReadyListsState();
}

class _ReadyListsState extends State<ReadyLists> {
  final _paper = GlobalKey();
  String _which = '${readyLists.first['id']}';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Catalog.instance
      ..addListener(_redraw)
      ..ensure();
  }

  @override
  void dispose() {
    Catalog.instance.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  Future<void> _addAll(List<(String, _Line)> fresh) async {
    setState(() => _busy = true);
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final body = [
        for (final (k, (group, x)) in fresh.indexed)
          () {
            final (qty, unit) = splitQty(x.qty);
            final name = x.c == null ? x.name : str(x.c!['name']);
            final own = str(x.c?['unit']);
            return {
              'name': name,
              'group': truthy(x.c?['group']) ? x.c!['group'] : group,
              'qty': qty,
              'unit': unit.isNotEmpty ? unit : own.isNotEmpty ? own : Catalog.instance.guessUnit(name),
              'budget': 0,
              if (x.c != null) 'catalogId': x.c!['_id'],
              'order': now + k,
            };
          }(),
      ];
      final added = await FundApi.addItems(widget.id, body, {'saveToCatalog': false});
      notifySuccess('${bn(added.length)}টি জিনিস ফর্দে যোগ হয়েছে। বাজেট ০; জিনিসে চাপ দিয়ে বাজেট লেখা যায়।');
      await widget.onSaved();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = readyLists.firstWhere((l) => l['id'] == _which);
    final byKey = {for (final c in Catalog.instance.items) nameKey(c['name']): c};
    final have = {for (final i in widget.items) nameKey(i['name'])};
    final rows = <_Group>[
      for (final g in maps(list['groups']))
        (
          name: str(g['name']),
          items: [
            for (final it in (g['items'] as List).cast<List<dynamic>>())
              (name: str(it[0]), qty: it.length > 1 ? str(it[1]) : '', c: byKey[nameKey(it[0])], inFund: have.contains(nameKey(it[0]))),
          ],
        ),
    ];
    final total = rows.fold(0, (a, g) => a + g.items.length);
    final fresh = [for (final g in rows) for (final x in g.items) if (!x.inFund) (g.name, x)];
    final name = str(list['name']);
    return Sheet(
      wide: true,
      onClose: widget.onClose,
      title: 'তৈরি তালিকা',
      footer: widget.canWrite
          ? Btn(
              _busy ? 'যোগ হচ্ছে…' : fresh.isEmpty ? 'এই তালিকার সব জিনিস ফর্দে আছে' : '${list['emoji']} $name: ${bn(fresh.length)}টি জিনিস এক চাপে ফর্দে যোগ করুন',
              s: 15,
              full: true,
              p: pd(24, 12),
              onTap: _busy || fresh.isEmpty || Catalog.instance.data == null ? null : () => _addAll(fresh),
            )
          : null,
      child: vs([
        wr([
          for (final l in readyLists)
            () {
              final on = l['id'] == _which;
              return Tap(
                onTap: () => setState(() => _which = str(l['id'])),
                child: box(T('${l['emoji']}  ${l['name']}', s: 14, w: 600, c: on ? Colors.white : null), bg: on ? C.solid : C.surface, bd: on ? C.solid : C.line, r: 99, p: pd(16, 8)),
              );
            }(),
        ], gap: 8),
        gapH(12),
        T(
          '${list['note']} মোট ${bn(total)}টি জিনিস${widget.items.isEmpty ? '' : ', এর মধ্যে ${bn(total - fresh.length)}টি এই ফর্দে আগে থেকেই আছে'}।'
          '${widget.canWrite ? ' নিচের বোতামে বাকিগুলো একবারে যোগ হয়, বাজেট ০ থাকে; পরে প্রতিটি জিনিসে বাজেট লেখা যায়।' : ''}',
          s: 14,
          lh: 22.75,
          c: C.muted,
        ),
        gapH(12),
        ExportBar(node: _paper, fileBase: '$name-ফর্দের-তালিকা', title: '$name: ফর্দের তালিকা'),
        gapH(12),
        box(Paper(node: _paper, children: _listPaper(list, rows, total)), bd: C.line, r: 12, clip: true),
      ]),
    );
  }
}

/// কাগজে তালিকা: দুই কলামে দল ধরে, নম্বর, জিনিস, পরিমাণ আর টিকের ঘর
List<Widget> _listPaper(J list, List<_Group> rows, int total) {
  // দলগুলো ক্রম ঠিক রেখে দুই কলামে যতটা সম্ভব সমান ভাগ
  double tall(Iterable<_Group> g) => g.fold(0, (a, x) => a + x.items.length + 1.7);
  var cut = 1;
  double worst(int k) => [tall(rows.take(k)), tall(rows.skip(k))].reduce((a, b) => a > b ? a : b);
  for (var k = 2; k < rows.length; k++) {
    if (worst(k) < worst(cut)) cut = k;
  }
  var n = 0;
  Widget group(_Group g) => Padding(
        padding: po(b: 14),
        child: vs([
          Container(
            padding: po(b: 3),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Pc.brand, width: 1.5))),
            child: hs([
              box(null, w: 4, h: 14, r: 2, bg: Pc.brand),
              ex(pt(g.name, s: 14, w: 700, c: Pc.brand)),
              pt('${bn(g.items.length)}টি', s: 11, c: Pc.muted),
            ], gap: 8),
          ),
          for (final x in g.items)
            Container(
              padding: pd(0, 3.5),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Pc.rule))),
              child: hs([
                SizedBox(width: 28, child: pt('${bn(++n)}.', s: 12.5, c: Pc.muted)),
                ex(pt(x.c == null ? x.name : str(x.c!['name']), s: 12.5)),
                pt(x.qty, s: 12.5, c: Pc.muted),
                box(null, w: 12, h: 12, bd: Pc.muted, bw: 1.2, r: 3),
              ], gap: 8),
            ),
        ]),
      );
  final a = [for (final g in rows.take(cut)) group(g)], z = [for (final g in rows.skip(cut)) group(g)];
  return [
    PaperHead(kind: 'ফর্দের তালিকা', title: '${list['name']}: কী কী লাগে', sub: '${bn(rows.length)}টি দলে মোট ${bn(total)}টি জিনিস · পরিমাণ আনুমানিক'),
    gapH(10),
    pt('${list['note']} কেনা হলে ডানের ঘরে টিক দিন।', s: 12.5, c: Pc.muted),
    gapH(14),
    hs([ex(vs(a)), ex(vs(z))], gap: 26, x: top),
    paperFoot('রূপসী বাংলা ক্লাব · ${list['name']}ের ফর্দের তালিকা'),
  ];
}

/// ফর্দের পাতায় ঢোকার বোতাম
Widget readyListButton(VoidCallback onTap, {bool full = false}) =>
    Btn.soft('তৈরি তালিকা (পূজা, বনভোজন, খেলাধুলা…)', icon: 'list', iconSize: 16, full: full, p: full ? pd(16, 12) : null, onTap: onTap);
