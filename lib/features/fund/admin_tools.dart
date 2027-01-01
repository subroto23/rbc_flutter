import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

const _kindLabel = {'entry': 'লেনদেন', 'item': 'ফর্দের জিনিস', 'pledge': 'ধার্য চাঁদা', 'event': 'তহবিল'};

/// নিশ্চিত হয়ে কাজ চালানো, সফল হলে বার্তা। চিরতরে মোছায় [typed]: "delete" লিখতে হয়।
Future<bool> adminRun({required String title, String? text, String confirmText = 'মুছুন', String? ok, required Future<void> Function() fn, bool danger = true, bool typed = false}) async {
  if (!await confirmAction(title: title, text: text, confirmText: confirmText, danger: danger)) return false;
  if (typed && !await confirmTyped(title: 'শেষবার নিশ্চিত হোন', text: 'এটি আর কখনো ফেরানো যাবে না।')) return false;
  try {
    await fn();
    if (ok != null) notifySuccess(ok);
    return true;
  } catch (e) {
    notifyError(e);
    return false;
  }
}

const _purgeText = 'এই তহবিলের সব লেনদেন, ফর্দ, চাঁদা, আয়োজন ও ইতিহাস ডেটাবেজ থেকে চিরতরে মুছে যাবে। আর কখনো ফেরানো যাবে না।';

/// ইভেন্টের পাতার মাথায়: শুধু সুপার অ্যাডমিন দেখেন।
class AdminBar extends StatefulWidget {
  const AdminBar({super.key, required this.id, required this.event, required this.onChanged, required this.onGone});

  final String id;
  final J event;
  final VoidCallback onChanged, onGone;

  @override
  State<AdminBar> createState() => _AdminBarState();
}

class _AdminBarState extends State<AdminBar> {
  bool _trash = false;

  Future<void> _hide() async {
    final hidden = truthy(widget.event['hidden']);
    final done = await adminRun(
      title: hidden ? 'তহবিলটি আবার সবাইকে দেখাবেন?' : 'তহবিলটি লুকাবেন?',
      text: hidden ? 'আগের মতো যাঁদের দেখার অনুমতি আছে, তাঁরা দেখতে পাবেন।' : 'আপনি (সুপার অ্যাডমিন) ছাড়া কেউ দেখতে পাবেন না, টিমও না। পরে আবার দেখাতে পারবেন।',
      confirmText: hidden ? 'দেখান' : 'লুকান',
      danger: !hidden,
      ok: hidden ? 'এখন সবাই দেখতে পাচ্ছেন' : 'লুকানো হয়েছে',
      fn: () => FundApi.setHidden(widget.id, !hidden),
    );
    if (done) widget.onChanged();
  }

  Future<void> _remove() async {
    final done = await adminRun(
      title: '“${widget.event['title']}” মুছে ফেলবেন?',
      text: 'তালিকা থেকে সরে যাবে, কেউ দেখতে পাবেন না। সব হিসাব সংরক্ষিত থাকবে; “সব তহবিল” পাতার “মুছে ফেলা” থেকে ফিরিয়ে আনা যাবে।',
      ok: 'মুছে ফেলা হয়েছে',
      fn: () => FundApi.removeEvent(widget.id),
    );
    if (done) widget.onGone();
  }

  Future<void> _purge() async {
    final done = await adminRun(
      title: '“${widget.event['title']}” চিরতরে মুছবেন?',
      text: '$_purgeText আগে রিপোর্ট PDF ডাউনলোড করে রাখুন।',
      typed: true,
      confirmText: 'চিরতরে মুছুন',
      ok: 'চিরতরে মুছে ফেলা হয়েছে',
      fn: () => FundApi.purge(widget.id),
    );
    if (done) widget.onGone();
  }

  Future<void> _restore() async {
    final done = await adminRun(title: 'তহবিলটি ফিরিয়ে আনবেন?', confirmText: 'ফিরিয়ে আনুন', danger: false, ok: 'ফিরিয়ে আনা হয়েছে', fn: () => FundApi.restore(widget.id));
    if (done) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    Widget btn(String text, VoidCallback run, [Color? c]) => Btn.soft(text, onTap: run, r: 8, p: pd(16, 6), c: c);
    return box(
      vs([
        wr([
          hs([Ic('shield', size: 13, c: C.muted), T('সুপার অ্যাডমিন', s: 12, w: 600, c: C.muted)], gap: 4, min: true),
          if (truthy(e['deleted'])) pill('মুছে ফেলা', bg: dl(tw('rose', 100), tw('rose', 500, .15)), c: tone('rose', 700, 300)),
          if (truthy(e['hidden'])) pill('লুকানো', bg: dl(tw('slate', 200), tw('slate', 500, .2)), c: dl(tw('slate', 700), tw('slate', 200))),
        ], gap: 8),
        wr(
          truthy(e['deleted'])
              ? [Btn('ফিরিয়ে আনুন', onTap: _restore, r: 8, p: pd(24, 6), s: 14), btn('চিরতরে মুছুন', _purge, tw('rose', 600))]
              : [
                  btn('মুছে ফেলা', () => setState(() => _trash = true)),
                  btn(truthy(e['hidden']) ? 'সবাইকে দেখান' : 'লুকান', _hide),
                  btn('তহবিল মুছুন', _remove, tw('rose', 600)),
                  btn('চিরতরে মুছুন', _purge, tw('rose', 700)),
                ],
          gap: 8,
          m: WrapAlignment.end,
        ),
        if (_trash) _TrashSheet(id: widget.id, onClose: () => setState(() => _trash = false), onChanged: widget.onChanged),
      ], gap: 8),
      bg: C.lineA(.2),
      p: pd(16, 10),
    );
  }
}

class _TrashRow extends StatelessWidget {
  const _TrashRow({required this.title, this.amount, required this.sub, required this.onBack, required this.onPurge});

  final String title, sub;
  final Object? amount;
  final VoidCallback onBack, onPurge;

  @override
  Widget build(BuildContext context) => Padding(
        padding: pd(12, 10),
        child: hs([
          ex(vs([TR([sp(title), if (amount != null) sp('  ${taka(amount)}', c: C.muted)], w: 600, max: 1), T(sub, s: 12, c: C.muted)])),
          vs([
            Btn.soft('ফিরিয়ে আনুন', onTap: onBack, r: 8, p: pd(16, 6)),
            Tap(onTap: onPurge, child: Padding(padding: pd(8, 4), child: T('চিরতরে মুছুন', s: 12, w: 600, c: tw('rose', 600), align: TextAlign.center))),
          ], gap: 4),
        ], gap: 12),
      );
}

/// এই তহবিলের মুছে ফেলা লেনদেন, ফর্দের জিনিস ও ধার্য নাম।
class _TrashSheet extends StatefulWidget {
  const _TrashSheet({required this.id, required this.onClose, required this.onChanged});

  final String id;
  final VoidCallback onClose, onChanged;

  @override
  State<_TrashSheet> createState() => _TrashSheetState();
}

class _TrashSheetState extends State<_TrashSheet> {
  List<J>? _list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var list = <J>[];
    try {
      list = await FundApi.trash(widget.id);
    } catch (e) {
      notifyError(e);
    }
    if (mounted) setState(() => _list = list);
  }

  Future<void> _back(J x) async {
    try {
      await FundApi.restore(widget.id, str(x['kind']), x['_id']);
      notifySuccess('ফিরিয়ে আনা হয়েছে');
      _load();
      widget.onChanged();
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _purge(J x) async {
    final done = await adminRun(
      title: '“${truthy(x['title']) ? x['title'] : _kindLabel[x['kind']]}” চিরতরে মুছবেন?',
      text: 'আর কোথাও দেখা যাবে না, ফেরানোও যাবে না।',
      typed: true,
      confirmText: 'চিরতরে মুছুন',
      ok: 'চিরতরে মুছে ফেলা হয়েছে',
      fn: () => FundApi.purge(widget.id, str(x['kind']), x['_id']),
    );
    if (done) _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Sheet(
      onClose: widget.onClose,
      title: 'মুছে ফেলা',
      child: vs([
        T('এগুলো কোনো হিসাবে আসছে না। “ফিরিয়ে আনুন” চাপলে আগের জায়গায় ফিরে যাবে।', s: 14, c: C.muted),
        if (list == null)
          const Skel(h: 96, r: 8, a: .4)
        else if (list.isEmpty)
          const Empty('কিছু মুছে ফেলা হয়নি।')
        else
          box(
            divided([
              for (final x in list)
                _TrashRow(
                  title: truthy(x['title']) ? str(x['title']) : _kindLabel[x['kind']] ?? '',
                  amount: x['amount'],
                  sub: joinParts([
                    x['kind'] == 'entry' ? kinds[x['type']]?.label ?? 'লেনদেন' : _kindLabel[x['kind']],
                    x['group'],
                    if (truthy(x['date'])) dateBn(x['date']),
                    if (truthy(x['by'])) 'মুছেছেন ${x['by']}',
                    dateBn(x['at'], Df.dmt),
                  ]),
                  onBack: () => _back(x),
                  onPurge: () => _purge(x),
                ),
            ]),
            bd: C.line,
            r: 8,
            clip: true,
          ),
      ], gap: 12),
    );
  }
}

/// "সব তহবিল" পাতায়: মুছে ফেলা তহবিলগুলো (শুধু সুপার অ্যাডমিন)।
class EventTrash extends StatefulWidget {
  const EventTrash({super.key, required this.onChanged});

  final VoidCallback onChanged;

  @override
  State<EventTrash> createState() => _EventTrashState();
}

class _EventTrashState extends State<EventTrash> {
  List<J>? _list;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var list = <J>[];
    try {
      list = await FundApi.trashEvents();
    } catch (e) {
      notifyError(e);
    }
    if (mounted) setState(() => _list = list);
  }

  Future<void> _back(J x) async {
    try {
      await FundApi.restore(idOf(x));
      notifySuccess('ফিরিয়ে আনা হয়েছে');
      _load();
      widget.onChanged();
    } catch (e) {
      notifyError(e);
    }
  }

  Future<void> _purge(J x) async {
    final done = await adminRun(title: '“${x['title']}” চিরতরে মুছবেন?', text: _purgeText, typed: true, confirmText: 'চিরতরে মুছুন', ok: 'চিরতরে মুছে ফেলা হয়েছে', fn: () => FundApi.purge(idOf(x)));
    if (done) _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null || list.isEmpty) {
      return Padding(padding: pd(0, 24), child: T(list == null ? 'আনা হচ্ছে…' : 'মুছে ফেলা কোনো তহবিল নেই।', s: 14, c: C.muted, align: TextAlign.center));
    }
    return box(
      divided([
        for (final x in list)
          _TrashRow(title: str(x['title']), sub: joinParts([if (truthy(x['by'])) 'মুছেছেন ${x['by']}', dateBn(x['at'], Df.dmt)]), onBack: () => _back(x), onPurge: () => _purge(x)),
      ]),
      bd: C.line,
      r: 8,
      clip: true,
    );
  }
}
