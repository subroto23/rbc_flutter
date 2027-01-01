import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';
import 'package:rbc_flutter_professional/features/fund/pronami_board.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:share_plus/share_plus.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

/*
 * পূজার প্রণামী: কোন পূজার তালিকা (চিপে বদল), সারাংশ, নাম, জমা-বিয়োগ-ইতিহাস (PronamiBoard), তালিকা তৈরি ও বন্ধ।
 */

const _pujas = ['দুর্গা পূজা', 'কালী পূজা', 'সরস্বতী পূজা', 'লক্ষ্মী পূজা', 'বিশ্বকর্মা পূজা', 'শিবরাত্রি', 'জন্মাষ্টমী', 'রথযাত্রা', 'দোলযাত্রা', 'মনসা পূজা'];

String campTitle(J c) => truthy(c['title']) ? str(c['title']) : '${c['name']} ${bnDigits(c['year'])}';

class PronamiDesk extends StatefulWidget {
  const PronamiDesk({super.key, required this.me, this.camp = ''});

  final Me me;
  final String camp;

  @override
  State<PronamiDesk> createState() => _PronamiDeskState();
}

class _PronamiDeskState extends State<PronamiDesk> {
  List<J>? _camps, _rows;
  J _fund = const {};
  Object? _error;
  late String _id = widget.camp;
  J? _edit; // {} = নতুন

  J get _camp => _camps?.where((c) => idOf(c) == _id).firstOrNull ?? const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final camps = maps(mapOf(await call('GET', '/cada/campaigns'))['payload']);
      if (!mounted) return;
      if (!camps.any((c) => idOf(c) == _id)) {
        final first = camps.where((c) => truthy(c['current'])).firstOrNull ?? camps.firstOrNull;
        _id = first == null ? '' : idOf(first);
      }
      setState(() {
        _camps = camps;
        _error = null;
      });
      await _loadRows();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _loadRows() async {
    final id = _id;
    if (id.isEmpty) return setState(() => _rows = const []);
    try {
      final list = pageOf(await call('GET', '/cada/details?campaign=$id'));
      if (!mounted || id != _id) return;
      setState(() {
        _error = null;
        _rows = [for (final c in maps(list['items'])) {'_id': c['_id'], 'name': c['name'], 'amount': numOf(c['fixedTk']), 'paid': numOf(c['paidTk']), 'group': str(c['group']), 'phone': str(c['phone'])}];
      });
      // তালিকাটি তহবিলে যুক্ত থাকলে কার হাতে কত টাকা
      final fund = str(mapOf(_camp['fund'])['_id']);
      var data = <String, dynamic>{};
      if (fund.isNotEmpty) {
        try {
          data = await FundApi.overview(fund);
        } catch (_) {}
      }
      if (mounted && id == _id) setState(() => _fund = data);
    } catch (e) {
      if (mounted && id == _id) setState(() => _error = e);
    }
  }

  void _pick(String id) {
    if (id == _id) return;
    setState(() {
      _id = id;
      _rows = null;
      _fund = const {};
    });
    _loadRows();
  }

  PronamiApi get _api {
    final id = _id;
    String one(String cid) => '/cada/details/$cid';
    return PronamiApi(
      addMany: (list) async {
        final r = mapOf(await call('POST', '/cada/details/bulk', {'campaignId': id, 'rows': [for (final x in list) {'name': x['name'], 'fixedTk': x['amount']}]}));
        final skipped = mapOf(r['payload'])['skipped'];
        return skipped is List ? skipped.length : 0;
      },
      edit: (cid, b) => call('PATCH', '/cada/details/update/$cid', {'name': b['name'], 'fixedTk': plain(b['amount'] ?? 0)}),
      pay: (cid, b) async => mapOf(mapOf(await call('POST', '${one(cid)}/payments', {...b, 'amount': plain(b['amount'])}))['payload']),
      receipt: (cid, pay) async => mapOf(mapOf(await call('GET', '${one(cid)}/receipt${pay.isEmpty ? '' : '?pay=$pay'}'))['payload']),
      setHolder: (cid, pay, holder) => call('PATCH', '${one(cid)}/payments/$pay', {'holder': holder}),
      payments: (cid) async {
        final r = mapOf(await call('GET', '${one(cid)}/payments'));
        return [
          for (final x in maps(mapOf(r['payload'])['history']))
            () {
              final by = mapOf(x['createdBy']), name = truthy(by['name']) ? by['name'] : by['email'];
              return <String, dynamic>{...x, 'date': x['date'] ?? x['createdAt'], 'holder': truthy(x['holder']) ? x['holder'] : str(by['name']), 'by': str(name)};
            }(),
        ];
      },
      remove: (cid) => call('DELETE', one(cid)),
    );
  }

  PronamiCash get _cash {
    final ev = mapOf(_fund['event']), holders = maps(_fund['holders']);
    return PronamiCash(
      holders: holders,
      people: {
        for (final k in const ['managers', 'assistants', 'committee'])
          for (final p in maps(ev[k])) str(p['name']),
        for (final h in holders) str(h['name']),
      }.where((n) => n.isNotEmpty && n != nobody).toList(),
      myName: widget.me.name,
      pick: true,
    );
  }

  Future<PadData> _pad(String _, String __) async {
    final list = _rows ?? const <J>[];
    double due(J r) => (numOf(r['amount']) - numOf(r['paid'])).clamp(0, double.infinity).toDouble();
    double sum(double Function(J) f) => list.fold(0, (s, r) => s + f(r));
    final fixed = sum((r) => numOf(r['amount'])), paid = sum((r) => numOf(r['paid'])), left = sum(due);
    String state(J r) => numOf(r['amount']) > 0 && due(r) == 0 ? 'ok' : numOf(r['paid']) > 0 ? 'part' : 'due';
    return PadData(
      cols: const [PadCol('#'), PadCol('নাম'), PadCol('ধার্য', right: true), PadCol('দিয়েছেন', right: true), PadCol('বাকি', right: true), PadCol('অবস্থা', nowrap: true)],
      rows: [for (final (i, r) in list.indexed) [bn(i + 1), str(r['name']), taka(r['amount']), taka(r['paid']), due(r) > 0 ? taka(due(r)) : '—', const {'ok': '✓ পরিশোধিত', 'part': 'আংশিক', 'due': 'বাকি'}[state(r)]!]],
      rowClass: [for (final r in list) state(r)],
      totals: ['', 'মোট', taka(fixed), taka(paid), taka(left), ''],
      summary: [('মোট ধার্য', taka(fixed), ''), ('আদায় হয়েছে', taka(paid), 'ok'), ('বাকি আছে', taka(left), 'due')],
      legend: 'সবুজ সারি = পুরো পরিশোধিত · হলুদ = আংশিক দিয়েছেন · লাল দাগ = এখনো দেননি',
    );
  }

  Future<void> _share() async {
    if (_camp['published'] == false) return notifyError('এই তালিকা প্রণামী পাতায় দেখানো হচ্ছে না; “তালিকার সেটিং” থেকে প্রকাশ করলে শেয়ার করা যাবে');
    await Share.share('${campTitle(_camp)} · প্রণামীর তালিকা — কে কত দিয়েছেন, কত বাকি\nhttps://www.rbcweb.site/pujacada/$_id');
  }

  List<Widget> _before(bool closed) {
    final c = _camp, year = numOf(c['year']).toInt(), fund = mapOf(c['fund']);
    return [
      wr([
        if (truthy(c['current'])) chip('বর্তমান'),
        closed ? chip('বন্ধ · সংরক্ষিত', 'muted') : chip('চলমান', 'success'),
        if (!truthy(c['published'])) chip('অপ্রকাশিত', 'accent'),
        if (fund.isNotEmpty) Tap(onTap: () => openLink(context, '/fund/${idOf(fund)}#pledges'), child: chip('পুরো আয়-ব্যয়: তহবিল →')),
      ], gap: 6),
      hs([
        ex(Btn.soft('শেয়ার', icon: 'link', iconSize: 15, p: pd(8, 9), onTap: _share)),
        ex(PadButton(title: '${campTitle(c)} · প্রণামী', label: 'প্যাড', range: false, load: _pad)),
        ex(Btn.soft('সেটিং', icon: 'edit', iconSize: 15, p: pd(8, 9), onTap: () => setState(() => _edit = c))),
      ], gap: 8),
      if (!closed && year > 0 && year < int.parse(todayIso().substring(0, 4)))
        note('⚠ এটি ${bnDigits(year)} সালের তালিকা। এখানে কিছু বদলালে সেই বছরের হিসাব বদলাবে। এ বছরের জন্য “নতুন পূজা” খুলুন, সেখানে এই তালিকার নাম ও ধার্য আনা যায় (জমা শূন্য থেকে)।', bg: tint('amber'), c: tone('amber', 900, 200), r: 12, p: pd(16, 10)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final camps = _camps, closed = _camp['status'] == 'closed';
    return Stack(children: [
      Padding(
        padding: po(b: MediaQuery.viewInsetsOf(context).bottom),
        child: PullRefresh(
          onRefresh: _load,
          color: C.brand,
          child: CustomScrollView(primary: false, physics: const AlwaysScrollableScrollPhysics(), slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: vs([
                  hs([ex(const T('পূজার প্রণামী', s: 24, w: 700)), Btn.soft('নতুন পূজা', icon: 'plus', iconSize: 15, p: pd(14, 8), onTap: () => setState(() => _edit = {}))]),
                  if (camps == null)
                    _error == null ? const Loading(rows: 4) : loadFailed(_error!, _load)
                  else if (camps.isEmpty)
                    Nothing('এখনো কোনো প্রণামীর তালিকা নেই', child: Padding(padding: po(t: 8), child: Btn('প্রথম তালিকা খুলুন', onTap: () => setState(() => _edit = {}))))
                  else
                    hScroll([
                      for (final c in camps)
                        Tap(
                          onTap: () => _pick(idOf(c)),
                          child: box(T('${campTitle(c)}${c['status'] == 'closed' ? ' 🔒' : ''}', s: 14, w: 600, c: idOf(c) == _id ? Colors.white : C.ink), bg: idOf(c) == _id ? C.solid : C.surface, bd: idOf(c) == _id ? C.solid : C.line, r: 99, p: pd(16, 8)),
                        ),
                    ], gap: 8),
                  if (camps != null && camps.isNotEmpty && _rows == null) _error == null ? const Loading() : loadFailed(_error!, _load),
                ], gap: 12),
              ),
            ),
            if (camps != null && camps.isNotEmpty && _rows != null)
              SliverPadding(
                padding: po(l: 16, r: 16, b: 96 + MediaQuery.paddingOf(context).bottom),
                sliver: PronamiBoard(
                  key: ValueKey(_id),
                  rows: _rows!,
                  api: _api,
                  onChanged: _loadRows,
                  write: !closed,
                  minus: true,
                  remove: widget.me.admin,
                  listId: _id,
                  cash: _cash,
                  closedNote: closed ? '${campTitle(_camp)}-এর তালিকা বন্ধ (সংরক্ষিত): শুধু দেখা ও প্যাডে নামানো যাবে। আবার চালু করতে “সেটিং”।' : '',
                  before: _before(closed),
                ),
              ),
          ]),
        ),
      ),
      if (_edit != null)
        _CampSheet(
          camp: _edit!,
          camps: camps ?? const [],
          onClose: () => setState(() => _edit = null),
          onDone: (id) {
            setState(() {
              _edit = null;
              if (id != _id) _rows = null;
              _id = id;
            });
            _load();
          },
        ),
    ]);
  }
}

class _CampSheet extends StatefulWidget {
  const _CampSheet({required this.camp, required this.camps, required this.onClose, required this.onDone});

  final J camp;
  final List<J> camps;
  final VoidCallback onClose;
  final ValueChanged<String> onDone;

  @override
  State<_CampSheet> createState() => _CampSheetState();
}

class _CampSheetState extends State<_CampSheet> {
  late final _old = widget.camp, _new = _old.isEmpty;
  late String _name = _new ? 'দুর্গা পূজা' : str(_old['name']), _year = _new ? todayIso().substring(0, 4) : plain(_old['year']), _note = str(_old['note']);
  late bool _public = _new || _old['published'] != false, _current = _new || truthy(_old['current']), _closed = _old['status'] == 'closed';
  late String _from = _new && widget.camps.isNotEmpty ? idOf(widget.camps.first) : '';
  bool _amounts = true, _busy = false;

  int? get _y {
    final y = int.tryParse(enDigits(_year).trim());
    return y != null && y >= 2000 && y <= 2100 ? y : null;
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final y = _y;
    if (_name.trim().isEmpty) return notifyError('পূজার নাম লিখুন');
    if (y == null) return notifyError('সঠিক সাল লিখুন (যেমন ২০২৬)');
    final body = {'name': _name.trim(), 'year': y, 'note': _note.trim(), 'published': _public};
    await _run(() async {
      if (_new) {
        final r = mapOf(mapOf(await call('POST', '/cada/campaigns', {...body, 'makeCurrent': _current, if (_from.isNotEmpty) 'copyFrom': _from, 'copyAmounts': _amounts}))['payload']);
        notifySuccess(numOf(r['copied']) > 0 ? 'নতুন তালিকা তৈরি হয়েছে, ${bn(r['copied'])} জনের নাম যোগ হয়েছে' : 'নতুন তালিকা তৈরি হয়েছে');
        widget.onDone(str(r['insertedId']));
      } else {
        await call('PATCH', '/cada/campaigns/${idOf(_old)}', {...body, 'status': _closed ? 'closed' : 'active', if (_current && !truthy(_old['current'])) 'current': true});
        notifySuccess('তালিকা হালনাগাদ হয়েছে');
        widget.onDone(idOf(_old));
      }
    });
  }

  Future<void> _delete() async {
    if (!await confirmAction(title: '${campTitle(_old)} মুছবেন?', text: 'শুধু খালি তালিকা মোছা যায়। হিসাব থাকলে বন্ধ করে রাখুন।', confirmText: 'হ্যাঁ, মুছুন')) return;
    if (!mounted) return;
    await _run(() async {
      await call('DELETE', '/cada/campaigns/${idOf(_old)}');
      notifySuccess('তালিকা মুছে ফেলা হয়েছে');
      widget.onDone('');
    });
  }

  Widget _toggle(bool v, ValueChanged<bool> set, String title, String text) => Tap(
        onTap: () => setState(() => set(!v)),
        child: box(
          hs([
            Padding(padding: po(t: 2), child: Check(value: v, size: 20, onChange: (x) => setState(() => set(x)))),
            ex(vs([T(title, s: 14, w: 600), T(text, s: 12, c: C.muted)])),
          ], gap: 8, x: top),
          bd: C.line,
          r: 12,
          p: pa(10),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final source = widget.camps.where((c) => idOf(c) == _from).firstOrNull;
    final empty = numOf(mapOf(_old['stats'])['count']) == 0;
    return Sheet(
      onClose: widget.onClose,
      title: _new ? 'নতুন প্রণামীর তালিকা' : 'তালিকা সম্পাদনা',
      footer: hs([
        if (!_new && empty) Tap(onTap: _busy ? null : _delete, child: Padding(padding: pd(4, 10), child: T('তালিকা মুছুন', s: 14, w: 600, c: C.danger))),
        ex(Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : _new ? 'তালিকা তৈরি করুন' : 'সংরক্ষণ করুন', onTap: _save, busy: _busy, full: true)),
      ], gap: 12),
      child: vs([
        T(_new ? 'প্রতিটি পূজা ও বছরের জন্য আলাদা তালিকা; আগেরগুলো ইতিহাসে থেকে যায়।' : campTitle(_old), s: 14, c: C.muted),
        hs([
          ex(field('পূজার নাম', Combo(live: true, value: _name, options: opts(_pujas), onChange: (v, _) => setState(() => _name = v)))),
          SizedBox(width: 96, child: field('সাল', Input(value: _year, number: true, maxLength: 4, allow: digitsOnly, onChanged: (v) => setState(() => _year = v)))),
        ], gap: 12),
        wr([for (final p in _pujas.take(6)) Tap(onTap: () => setState(() => _name = p), child: chip(p, _name == p ? 'brand' : 'muted'))], gap: 6),
        box(T('${_name.trim().isEmpty ? 'পূজার নাম' : _name.trim()} ${_y == null ? '' : bnDigits(_y)}', s: 16, w: 700, c: C.brand, align: TextAlign.center), bg: C.brandA(.06), r: 12, p: pd(12, 8)),
        field('নোট (ঐচ্ছিক)', Input(value: _note, maxLength: 300, hint: 'যেমন: পূজা কমিটির সিদ্ধান্ত অনুযায়ী ধার্য', onChanged: (v) => _note = v)),
        if (_new && widget.camps.isNotEmpty)
          field(
            'আগের তালিকা থেকে নামগুলো আনুন',
            vs([
              Pick(
                value: _from,
                onChange: (v) => setState(() => _from = v),
                options: [const Opt('না, খালি তালিকা শুরু করুন', value: ''), for (final c in widget.camps) Opt(campTitle(c), value: idOf(c), hint: '${bn(mapOf(c['stats'])['count'])} জন')],
              ),
              if (_from.isNotEmpty) ...[
                _toggle(_amounts, (v) => _amounts = v, 'ধার্য টাকাও আনুন', 'আগের বছরের ধার্য টাকা থাকবে; পরে বদলানো যাবে। দেওয়া টাকা শূন্য থেকে শুরু।'),
                T('${bn(mapOf(source?['stats'])['count'])} জনের নাম নতুন তালিকায় যোগ হবে। আগের তালিকা যেমন ছিল তেমনই থাকবে।', s: 12, c: C.muted),
              ],
            ], gap: 8),
          ),
        _toggle(_public, (v) => _public = v, 'সবার জন্য প্রকাশ করুন', 'সদস্যরা প্রণামীর পাতায় এই তালিকা দেখতে পাবেন'),
        if (_new || !truthy(_old['current'])) _toggle(_current, (v) => _current = v, 'বর্তমান তালিকা করুন', 'ড্যাশবোর্ড ও প্রণামী পাতায় এটি আগে খুলবে'),
        if (!_new) _toggle(_closed, (v) => _closed = v, 'তালিকা বন্ধ করুন (সংরক্ষিত)', 'পূজা শেষ হলে বন্ধ করুন: তখন আর যোগ/জমা/এডিট করা যাবে না, তবে যেকোনো সময় দেখা ও ডাউনলোড করা যাবে। চাইলে আবার চালু করা যায়।'),
      ], gap: 14),
    );
  }
}
