import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/features/panjika/day.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';

/// সব বছরের তালিকা: খুললে সামনের দিনটিতে, উপরে-নিচে সরালে আগের ও পরের বছর আসতে থাকে।
class Feed extends StatefulWidget {
  const Feed(this.kind, {super.key});

  final String kind;

  @override
  State<Feed> createState() => _FeedState();
}

typedef _Month = ({int by, PDay first, List<Item> items});

class _FeedState extends State<Feed> {
  final _scroll = ScrollController(), _nextKey = GlobalKey(), _center = GlobalKey();

  /// সামনের দিনের মাস থেকে পরের মাসগুলো, আর তার আগেরগুলো (কাছেরটি আগে)
  final _after = <_Month>[], _before = <_Month>[];
  late int _hi, _lo;
  int _nextDay = 0;
  Almanac? _a;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = Pan.of(context);
    if (_a != null) return;
    _a = a;
    final next = a.next((x) => a.inFeed(widget.kind, x), max: 800);
    _hi = _lo = next?.by ?? a.today.by;
    _nextDay = next == null ? 0 : a.day(next).key;
    final all = _year(_hi);
    final at = all.indexWhere((m) => m.items.any((x) => x.day.key == _nextDay));
    _after.addAll(all.skip(at < 0 ? 0 : at));
    _before.addAll(all.take(at < 0 ? 0 : at).toList().reversed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _toNext());
  }

  List<_Month> _year(int by) => [for (final (first, items) in _a!.feedYear(widget.kind, by)) (by: by, first: first, items: items)];

  /// সামনের দিনটি পর্দার উপর থেকে এক-তৃতীয়াংশ নিচে
  void _toNext() {
    final item = _nextKey.currentContext?.findRenderObject() as RenderBox?, view = context.findRenderObject() as RenderBox?;
    if (!mounted) return;
    if (item != null && view != null && _scroll.hasClients) {
      final y = item.localToGlobal(Offset.zero, ancestor: view).dy;
      _scroll.jumpTo(_scroll.offset + y - (view.size.height - item.size.height) / 3);
    }
    setState(() => _ready = true);
  }

  _Month? _later(int i) {
    while (i >= _after.length && _hi < _a!.maxYear) {
      _after.addAll(_year(++_hi));
    }
    return i < _after.length ? _after[i] : null;
  }

  _Month? _earlier(int i) {
    while (i >= _before.length && _lo > _a!.minYear) {
      _before.addAll(_year(--_lo).reversed);
    }
    return i < _before.length ? _before[i] : null;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget? _block(_Month? m) => m == null ? null : Padding(padding: pd(12), child: MonthBlock(title: '${bMonths[m.first.bm]} ${bnNum(m.by)}', side: '${gMonths[m.first.m - 1]} ${bnNum(m.first.y)}', child: _list(m.items)));

  Widget _list(List<Item> items) => box(
        vs([for (final (i, x) in items.indexed) EventRow(x, key: x.day.key == _nextDay ? _nextKey : null, next: x.day.key == _nextDay, line: i > 0)]),
        bg: P.card,
        bd: lit(0xFFE9E3DC),
        r: 14,
        clip: true,
      );

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: _ready ? 1 : 0,
        child: CustomScrollView(
          controller: _scroll,
          center: _center,
          slivers: [
            SliverList(delegate: SliverChildBuilderDelegate((_, i) => _block(_earlier(i)))),
            SliverList(key: _center, delegate: SliverChildBuilderDelegate((_, i) => _block(_later(i)))),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      );
}

/// মাসের শিরোনাম তার তালিকা পার না হওয়া পর্যন্ত উপরে আটকে থাকে।
class MonthBlock extends StatelessWidget {
  const MonthBlock({super.key, required this.title, required this.side, required this.child});

  static const _h = 50.0;
  final String title, side;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: po(b: 4),
        child: Stack(children: [
          Padding(padding: po(t: _h), child: child),
          Positioned.fill(
            child: Builder(
              builder: (inner) => Flow(
                delegate: _Stick(Scrollable.of(context), inner),
                children: [
                  box(
                    hs([ex(K(title, s: 16)), K(side, s: 13.5, c: P.muted)]),
                    h: _h,
                    bg: P.bg,
                    p: po(l: 4, r: 4, t: 10, b: 2),
                  ),
                ],
              ),
            ),
          ),
        ]),
      );
}

class _Stick extends FlowDelegate {
  _Stick(this.scroll, this.block) : super(repaint: scroll.position);

  final ScrollableState scroll;
  final BuildContext block;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints c) => BoxConstraints.tightFor(width: c.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    final me = block.findRenderObject() as RenderBox?, view = scroll.context.findRenderObject() as RenderBox?;
    if (me == null || view == null || !me.attached) return;
    final y = me.localToGlobal(Offset.zero, ancestor: view).dy;
    context.paintChild(0, transform: Matrix4.translationValues(0, (-y).clamp(0, (me.size.height - MonthBlock._h).clamp(0, double.infinity)), 0));
  }

  @override
  bool shouldRepaint(_Stick old) => old.scroll != scroll || old.block != block;
}
