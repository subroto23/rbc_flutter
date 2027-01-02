import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

String _norm(Object? s) => str(s).replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

/// প্রণামীর তালিকার বাইরে আগে আলাদা করে লেখা চাঁদা ও প্রণামী: ম্যানেজার নাম মিলিয়ে একটি একটি করে তালিকার জমা হিসেবে নেন।
/// তহবিলের মোট টাকা ও কার হাতে কত, কিছুই বদলায় না; শুধু টাকাটা সেই নামের জমায় ধরা হয়।
class UnlistedChada extends StatefulWidget {
  const UnlistedChada({super.key, required this.scope});

  final FundScope scope;

  @override
  State<UnlistedChada> createState() => _UnlistedChadaState();
}

class _UnlistedChadaState extends State<UnlistedChada> {
  List<J> _rows = const [];
  final _picked = <String, String>{};
  bool _open = false;
  String _busy = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(UnlistedChada old) {
    super.didUpdateWidget(old);
    if (!identical(old.scope.data, widget.scope.data)) _load();
  }

  Future<void> _load() async {
    try {
      final rows = await FundApi.unlisted(widget.scope.id);
      if (mounted) setState(() => _rows = rows);
    } catch (_) {
      // পুরোনো সার্ভার বা নেট না থাকলে ঘরটি দেখানো হয় না
    }
  }

  List<J> get _people => [for (final p in maps(widget.scope.data['pledges'])) if (truthy(p['linked'])) p];

  /// নিজে থেকে শুধু হুবহু একই নাম বসে; বাকিগুলো ম্যানেজার বাছেন
  J? _personOf(J r) {
    final id = _picked[idOf(r)];
    return _people.where((p) => id != null ? idOf(p) == id : _norm(r['party']).isNotEmpty && _norm(p['name']) == _norm(r['party'])).firstOrNull;
  }

  Future<void> _move(J r, J p) async {
    final paid = numOf(p['paid']), amount = numOf(r['amount']);
    final ok = await confirmAction(
      title: '${taka(amount)} ${p['name']}-এর নামে নেবেন?',
      text: 'তালিকায় এই নামে এখন জমা ${taka(paid)}, নেওয়ার পর হবে ${taka(paid + amount)}। একই টাকা আগেই তালিকায় লেখা থাকলে নেবেন না, দুবার ধরা হবে। নেওয়ার পর আর আলাদা লেখায় ফেরানো যায় না।',
      confirmText: 'তালিকায় নিন',
      danger: false,
    );
    if (!ok || !mounted) return;
    setState(() => _busy = idOf(r));
    try {
      await FundApi.moveToPronami(widget.scope.id, idOf(r), idOf(p));
      notifySuccess('প্রণামীর তালিকায় নেওয়া হয়েছে');
      if (mounted) setState(() => _rows = [for (final x in _rows) if (idOf(x) != idOf(r)) x]);
      widget.scope.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) return const SizedBox.shrink();
    final total = _rows.fold<double>(0, (t, r) => t + numOf(r['amount']));
    return box(
      vs([
        hs([
          ex(T('তালিকার বাইরে লেখা ${bn(_rows.length)}টি চাঁদা ও প্রণামী', w: 700)),
          Btn.soft(_open ? 'বন্ধ করুন' : 'মেলান', r: 8, p: pd(14, 6), onTap: () => setState(() => _open = !_open)),
        ], gap: 12),
        gapH(4),
        T('আয়ে ${taka(total)} ধরা আছে, কিন্তু কারো নামের জমায় নেই। নাম মিলিয়ে তালিকায় নিন; তহবিলের মোট টাকা একই থাকবে।', s: 14, lh: 22.75, c: C.muted),
        if (_open)
          for (final r in _rows) _row(r),
      ]),
      bg: tint('amber'),
      bd: tw('amber', 500, .4),
      r: 12,
      p: pa(16),
    );
  }

  Widget _row(J r) {
    final p = _personOf(r), id = idOf(r);
    return box(
      vs([
        hs([ex(T(truthy(r['party']) ? str(r['party']) : 'নাম লেখা নেই', w: 700, max: 1)), T(taka(r['amount']), w: 700, c: tone('emerald'))], gap: 12),
        T(joinParts([str(fundSources[r['source']]), dateBn(r['date']), if (truthy(r['holder'])) '${r['holder']}-এর হাতে', str(r['note'])], ' · '), s: 12, c: C.muted),
        gapH(8),
        hs([
          ex(Combo(
            value: str(p?['name']),
            free: false,
            max: 500,
            hint: 'তালিকার কোন নাম?',
            options: [for (final x in _people) Opt(str(x['name']), value: idOf(x), hint: numOf(x['due']) > 0 ? 'বাকি ${taka(x['due'])}' : '', group: truthy(x['group']) ? str(x['group']) : null)],
            onChange: (_, o) => setState(() => _picked[id] = o?.value ?? ''),
          )),
          Btn(_busy == id ? '…' : 'নিন', r: 8, p: pd(14, 12), onTap: p == null || _busy.isNotEmpty ? null : () => _move(r, p)),
        ], gap: 8),
      ]),
      mg: po(t: 12),
      bg: C.surface,
      bd: C.line,
      r: 8,
      p: pa(12),
    );
  }
}
