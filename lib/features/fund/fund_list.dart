import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/fund/admin_tools.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/fund_page.dart';
import 'package:rbc_flutter_professional/features/fund/people_picker.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

/// প্রথম পাতা: সব তহবিল এক নজরে।
class FundListPage extends StatelessWidget {
  const FundListPage({super.key});

  @override
  Widget build(BuildContext context) => const WebFrame(child: _FundList());
}

class _FundList extends StatefulWidget {
  const _FundList();

  @override
  State<_FundList> createState() => _FundListState();
}

class _FundListState extends State<_FundList> {
  List<J>? _list;
  String _err = '', _panel = '';
  bool _creating = false, _menu = false, _closed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await FundApi.list();
      if (mounted) {
        setState(() {
          _list = list;
          _err = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _err = errText(e));
    }
  }

  Future<void> _open(String id, [String tab = '']) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FundPage(id: id, tab: tab)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthController>().user?.role;
    final admin = role == 'admin';
    final list = _list;
    final active = [for (final e in list ?? <J>[]) if (e['status'] != 'closed') e];
    final closed = [for (final e in list ?? <J>[]) if (e['status'] == 'closed') e];
    final shown = _closed ? closed : active;
    double sum(String k) => active.fold(0, (a, e) => a + numOf(mapOf(e['totals'])[k]));
    final pending = (list ?? []).fold<int>(0, (a, e) => a + (truthy(mapOf(e['me'])['manager']) ? numOf(e['pending']).toInt() : 0));
    final mine = (list ?? []).where((e) => truthy(mapOf(e['me'])['member'])).length;

    return Stack(
      children: [
        Column(
          children: [
            TopBar(
              title: 'তহবিল',
              subtitle: 'পূজা ও অনুষ্ঠানের লাইভ হিসাব',
              onBack: () => Navigator.maybePop(context),
              onMenu: () => setState(() => _menu = true),
              right: [if (admin) IconBtn(onTap: () => setState(() => _creating = true), icon: 'plus', iconSize: 21, size: 40, label: 'নতুন তহবিল')],
            ),
            ex(PullRefresh(
              onRefresh: _load,
              color: C.brand,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: po(l: 12, r: 12, t: 12, b: 96),
                children: [
                  if (list != null && active.isNotEmpty)
                    box(
                      vs([
                        Padding(
                          padding: po(l: 16, r: 16, t: 16, b: 12),
                          child: vs([
                            T('চলমান ${bn(active.length)}টি তহবিলে এখন আছে', s: 12, lh: 20.4, w: 500, c: C.muted),
                            Padding(padding: po(t: 2), child: T(taka(sum('cash')), s: 32, lh: 40, w: 700, track: -.8, max: 1, c: sum('cash') < 0 ? tw('rose', 600) : null)),
                          ]),
                        ),
                        box(
                          statRow([
                            ('মোট আয়', taka(sum('income')), tw('emerald', 500)),
                            ('মোট ব্যয়', taka(sum('expense')), tw('rose', 500)),
                            ('আমার টিম', '${bn(mine)}টি', C.solid),
                          ]),
                          border: topLine(),
                        ),
                      ]),
                      bg: C.surface,
                      bd: C.line,
                      r: 16,
                    ),
                  if (pending > 0)
                    box(
                      hs([Ic('check', size: 17, c: tw('amber', 600)), ex(TR([b('${bn(pending)}টি এন্ট্রি'), sp(' আপনার অনুমোদনের অপেক্ষায়')], s: 14))], gap: 8),
                      mg: po(t: 12),
                      r: 12,
                      bd: dl(tw('amber', 300), tw('amber', 500, .4)),
                      bg: tint('amber'),
                      p: pd(14, 10),
                    ),
                  Padding(padding: po(t: list != null && active.isNotEmpty ? 12 : 0), child: const WhatsAppJoin()),
                  Padding(
                    padding: po(t: 16, b: 10),
                    child: hs([
                      const Expanded(child: T('তহবিলসমূহ', s: 15, w: 700)),
                      if (closed.isNotEmpty)
                        Segments(
                          value: _closed ? 'closed' : 'active',
                          onChange: (k) => setState(() => _closed = k == 'closed'),
                          options: {'active': 'চলমান ${bn(active.length)}', 'closed': 'শেষ ${bn(closed.length)}'},
                        ),
                    ], gap: 8),
                  ),
                  if (_err.isNotEmpty) Padding(padding: po(b: 12), child: vs([Empty(_err), Btn.soft('আবার চেষ্টা', onTap: _load)], gap: 8)),
                  if (list == null && _err.isEmpty) vs([for (var i = 0; i < 3; i++) const Skel(h: 128)], gap: 12),
                  if (list != null && list.isEmpty)
                    Empty(role == 'user' ? 'এই পাতাটি পাওয়া যায়নি।' : 'এখনো কোনো তহবিল খোলা হয়নি।')
                  else if (list != null && shown.isEmpty)
                    const Empty('এই তালিকায় কিছু নেই।'),
                  for (final e in shown) Padding(padding: po(b: 12), child: _EventCard(e, onTap: () => _open(idOf(e)))),
                ],
              ),
            )),
          ],
        ),
        SideDrawer(
          open: _menu,
          onClose: () => setState(() => _menu = false),
          heading: 'তহবিল',
          sections: [
            (null, [
              NavItem('all', 'wallet', 'সব তহবিল', () {}, active: true),
              if (admin) NavItem('new', 'plus', 'নতুন তহবিল খুলুন', () => setState(() => _creating = true)),
            ]),
            if (admin)
              ('সুপার অ্যাডমিন', [
                NavItem('backup', 'upload', 'Google Sheet ব্যাকআপ', () => setState(() => _panel = 'backup')),
                NavItem('trash', 'trash', 'মুছে ফেলা তহবিল', () => setState(() => _panel = 'trash')),
              ]),
            if (active.isNotEmpty)
              ('চলমান', [
                for (final e in active.take(8))
                  NavItem(idOf(e), 'ledger', str(e['title']), () => _open(idOf(e)), badge: truthy(mapOf(e['me'])['manager']) ? numOf(e['pending']).toInt() : 0),
              ]),
          ],
        ),
        if (admin && _panel.isNotEmpty)
          Sheet(
            onClose: () => setState(() => _panel = ''),
            title: _panel == 'trash' ? 'মুছে ফেলা তহবিল' : 'Google Sheet ব্যাকআপ',
            wide: true,
            child: _panel == 'trash' ? EventTrash(onChanged: _load) : const _BackupCard(),
          ),
        if (_creating)
          _CreateSheet(
            onClose: () => setState(() => _creating = false),
            onDone: (id) {
              setState(() => _creating = false);
              _open(id, 'team');
            },
          ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard(this.e, {required this.onTap});

  final J e;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = mapOf(e['totals']), me = mapOf(e['me']);
    final income = numOf(t['income']), expense = numOf(t['expense']);
    final sub = joinParts([e['place'], dateBn(e['startDate'], Df.dmy)]);
    return Tap(
      onTap: onTap,
      child: box(
        vs([
          hs([
            iconBox('ledger', size: 44, icon_: 21, bg: C.brandA(.1), c: C.brand),
            ex(vs([T(str(e['title']), s: 16, lh: 22, w: 700, max: 1), T(sub.isEmpty ? eventStatus[e['status']] ?? '' : sub, s: 12.5, c: C.muted, max: 1)])),
            vs([
              T(taka(t['cash']), s: 16, w: 700, c: numOf(t['cash']) < 0 ? tw('rose', 600) : null),
              T('তহবিলে', s: 11, c: C.muted),
            ], x: CrossAxisAlignment.end),
          ], gap: 12, x: top),
          Padding(padding: po(t: 12), child: Bar(expense, income, h: 6, c: tw('rose', 500))),
          Padding(
            padding: po(t: 8),
            child: hs([
              ex(wr([
                TR([sp('আয় '), b(taka(income))], s: 12, lh: 20.4, c: tone('emerald')),
                TR([sp('ব্যয় '), b(taka(expense))], s: 12, lh: 20.4, c: tone('rose')),
              ], gap: 12, run: 4)),
              wr([
                if (truthy(me['member'])) badge(truthy(me['manager']) ? 'ম্যানেজার' : 'সহকারী', s: 12, bg: tint('amber'), c: tone('amber', 700, 300)),
                if (truthy(e['hidden'])) badge('লুকানো', s: 12, bg: dl(tw('slate', 200), tw('slate', 500, .2)), c: dl(tw('slate', 700), tw('slate', 200))),
                if (truthy(e['pending']) && truthy(me['manager'])) badge('${bn(e['pending'])} অপেক্ষমাণ', s: 12, bg: tw('rose', 500), c: Colors.white),
              ], gap: 6),
            ], gap: 8, x: top),
          ),
        ]),
        bg: C.surface,
        bd: C.line,
        r: 12,
        p: pa(16),
      ),
    );
  }
}

/// Google Sheet-এ কপি চলছে কিনা, শেষ কবে, সমস্যা থাকলে কী করতে হবে।
class _BackupCard extends StatefulWidget {
  const _BackupCard();

  @override
  State<_BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<_BackupCard> {
  J? _st;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    J st;
    try {
      st = await FundApi.backupStatus();
    } catch (e) {
      st = {'error': errText(e)};
    }
    if (mounted) setState(() => _st = st);
  }

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      final r = await FundApi.backup();
      notifySuccess('Google Sheet-এ ${bn((r['tabs'] as List?)?.length ?? 0)}টি ট্যাবে পুরো ব্যাকআপ নেওয়া হয়েছে');
    } catch (e) {
      notifyError(e);
    }
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final st = _st;
    if (st == null) return const Skel(h: 64, a: .4);
    String when(Object? d) => truthy(d) ? dateBn(d, Df.dmt) : 'কখনো না';
    final bad = truthy(st['error']) || !truthy(st['enabled']);
    return box(
      vs([
        hs([
          box(null, w: 10, h: 10, r: 10, mg: po(t: 10), bg: bad ? tw('amber', 500) : tw('emerald', 500)),
          ex(vs([
            T('Google Sheet ব্যাকআপ ${bad ? '— কাজ করছে না' : 'চালু'}', w: 600),
            T(
              truthy(st['enabled'])
                  ? 'কেউ কিছু লিখলে কয়েক সেকেন্ডে শিটেও যায়। শেষ হালনাগাদ ${when(st['syncAt'])} · পুরো ব্যাকআপ ${when(st['fullAt'])}${truthy(st['waiting']) ? ' · ${bn(st['waiting'])}টি ট্যাব পাঠানো বাকি' : ''}'
                  : 'সার্ভারে Google-এর চাবি পাওয়া যায়নি।',
              s: 14,
              c: C.muted,
            ),
            if (truthy(st['error'])) T(str(st['error']), s: 14, c: dl(tw('amber', 800), tw('amber', 200))),
            if (truthy(st['error']) && truthy(st['serviceEmail'])) TR([sp('শিট শেয়ার করুন এই ইমেইলের সাথে (Editor): '), sp(str(st['serviceEmail']), w: 700, mono: true)], s: 12, c: C.muted),
          ])),
        ], gap: 12, x: top),
        hs([
          if (truthy(st['sheetUrl'])) ex(Btn.soft('শিট খুলুন', onTap: () => openOutside(str(st['sheetUrl'])), r: 8, p: pd(12, 8))),
          ex(Btn.soft(_busy ? 'চলছে…' : 'এখনই পুরো ব্যাকআপ', onTap: _run, busy: _busy, r: 8, p: pd(12, 8))),
        ], gap: 8),
      ], gap: 12),
      r: 12,
      p: pa(16),
      bd: bad ? dl(tw('amber', 300), tw('amber', 500, .4)) : C.line,
      bg: bad ? tint('amber') : C.surface,
    );
  }
}

class _CreateSheet extends StatefulWidget {
  const _CreateSheet({required this.onClose, required this.onDone});

  final VoidCallback onClose;
  final ValueChanged<String> onDone;

  @override
  State<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends State<_CreateSheet> {
  final J f = {'title': '', 'place': '', 'startDate': '', 'endDate': '', 'openingBalance': ''};
  List<J> _managers = [], _assistants = [];
  bool _busy = false;

  Future<void> _save() async {
    if (str(f['title']).trim().isEmpty) return notifyError('তহবিলের নাম দিন');
    setState(() => _busy = true);
    try {
      final e = await FundApi.createEvent({...f, 'openingBalance': numOf(f['openingBalance']), 'managers': peopleToServer(_managers), 'assistants': peopleToServer(_assistants)});
      widget.onDone(idOf(e));
    } catch (e) {
      notifyError(e);
      if (mounted) setState(() => _busy = false);
    }
  }

  void _set(String k, String v) => setState(() => f[k] = v);

  @override
  Widget build(BuildContext context) => Sheet(
        onClose: widget.onClose,
        title: 'নতুন তহবিল',
        footer: Btn(_busy ? 'খোলা হচ্ছে…' : 'তহবিল খুলুন', onTap: _save, busy: _busy, full: true, r: 8),
        child: vs([
          field('নাম', Input(value: str(f['title']), onChanged: (v) => _set('title', v), hint: 'যেমন: কাদিরদী সার্বজনীন দুর্গাপূজা ২০২৭')),
          field('স্থান', Input(value: str(f['place']), onChanged: (v) => _set('place', v))),
          hs([
            ex(field('শুরু', DateInput(value: str(f['startDate']), clear: true, onChanged: (v) => _set('startDate', v)))),
            ex(field('শেষ', DateInput(value: str(f['endDate']), clear: true, onChanged: (v) => _set('endDate', v)))),
          ], gap: 8),
          field('শুরুর জমা (আগের বছরের উদ্বৃত্ত ইত্যাদি)', Input(value: str(f['openingBalance']), number: true, allow: moneyChars, hint: '০', onChanged: (v) => _set('openingBalance', v))),
          field('ম্যানেজার (খালি রাখলে আপনি)', PeoplePicker(value: _managers, onChange: (v) => setState(() => _managers = v), others: _assistants, othersLabel: 'সহকারী', label: 'ম্যানেজার হিসেবে')),
          field('সহকারী', PeoplePicker(value: _assistants, onChange: (v) => setState(() => _assistants = v), others: _managers, othersLabel: 'ম্যানেজার', label: 'সহকারী হিসেবে')),
          T('কমিটি, ফর্দ ও ধার্য চাঁদা পরে যোগ করতে পারবেন।', s: 12, c: C.muted),
        ], gap: 12),
      );
}
