import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/admin_tools.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/pronami_board.dart';
import 'package:rbc_flutter_professional/features/fund/questions.dart';
import 'package:rbc_flutter_professional/features/fund/unlisted_chada.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:share_plus/share_plus.dart';

/// ইভেন্টের সাল: শিরোনামের শেষের সাল (যেমন "দুর্গা পূজা ২০২৬"), না থাকলে শুরুর তারিখের সাল।
int _eventYear(J event) {
  final m = RegExp(r'(20\d\d)\s*$').firstMatch(enDigits(event['title']));
  if (m != null) return int.parse(m[1]!);
  final start = str(event['startDate']);
  return (start.length >= 4 ? int.tryParse(start.substring(0, 4)) : null) ?? dhaka(uiNow()).year;
}

/*
 * ধার্য চাঁদা ও প্রণামী। প্রণামীর তালিকা যুক্ত থাকলে সব সেই তালিকায় লেখা হয়; না থাকলে ম্যানেজারের প্রথম "নাম যোগ"-এই
 * এই ইভেন্টের নিজস্ব তালিকা খোলে। আগের বছরের তালিকায় কখনো লেখা হয় না।
 */
class PledgesTab extends StatefulWidget {
  const PledgesTab({super.key, required this.scope});

  final FundScope scope;

  @override
  State<PledgesTab> createState() => _PledgesTabState();
}

class _PledgesTabState extends State<PledgesTab> {
  bool _opening = false;

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope, id = scope.id, event = scope.event;
    final pledges = maps(scope.data['pledges']);
    final linked = event['campaign'] is Map ? mapOf(event['campaign']) : null;
    final closed = event['status'] == 'closed' || linked?['status'] == 'closed';
    // জমা লেখা পুরনো ধার্য নাম থাকলে সেগুলো সরানো যায় না, তখন আগের মতো তহবিলের নিজের তালিকাতেই চলে
    final ownPaid = linked == null && pledges.any((p) => !truthy(p['linked']) && numOf(p['paid']) > 0);
    final autoOpen = linked == null && scope.manager && !ownPaid;
    final holders = maps(scope.data['holders']);

    final api = PronamiApi(
      addMany: (rows) async {
        if (autoOpen) {
          // প্রথম নাম যোগ: এই ইভেন্টের নামে নতুন প্রণামীর তালিকা খোলে, নামগুলো সেখানেই বসে
          await FundApi.openPronami(id, {'names': rows});
          return 0;
        }
        return rows.length - (await FundApi.addPledges(id, rows)).length;
      },
      edit: (pid, body) => FundApi.editPledge(id, pid, body),
      pay: (pid, body) => FundApi.payPledge(id, pid, body),
      payments: (pid) async => [
        for (final x in maps((await FundApi.entries(id, {'pledgeId': pid, 'limit': 200}))['items'])) {...x, 'by': mapOf(x['createdBy'])['name']},
      ],
      receipt: linked == null ? null : (pid, pay) => FundApi.pledgeReceipt(id, pid, pay),
      setHolder: linked == null ? null : (pid, pay, holder) => FundApi.pledgePayHolder(id, pid, pay, holder),
      remove: (pid) => FundApi.removePledge(id, pid),
      collect: (p) => scope.openEntry(preset: {'kind': 'income', 'source': 'chada', 'pledgeId': idOf(p), 'party': p['name']}),
      ask: (p) => scope.ask(aboutPledge(p)),
    );

    return PronamiBoard(
      rows: [for (final p in pledges) {...p, 'linked': truthy(p['linked'])}],
      api: api,
      onChanged: scope.reload,
      write: scope.member && !closed,
      minus: scope.manager,
      remove: truthy(scope.me['admin']),
      info: scope.member,
      listId: linked == null ? '' : idOf(linked),
      cash: linked == null
          ? null
          : PronamiCash(
              holders: holders,
              people: {
                for (final k in const ['managers', 'assistants', 'committee'])
                  for (final p in maps(event[k])) str(p['name']),
                for (final h in holders) str(h['name']),
              }.where((n) => n.isNotEmpty && n != nobody).toList(),
              myName: scope.myName,
              pick: scope.manager,
            ),
      closedNote: closed ? 'হিসাব বন্ধ: শুধু দেখা যাবে।' : '',
      emptyText: linked != null ? 'প্রণামীর তালিকায় এখনো কেউ নেই' : 'কার কাছে কত চাঁদা/প্রণামী ধার্য, তা “নাম যোগ” দিয়ে লিখুন',
      before: [
        if (linked != null) _LinkedCard(scope: scope, c: linked) else if (scope.manager && event['status'] != 'closed') _notOpen(),
        if (linked != null && scope.manager && !scope.locked && !closed) UnlistedChada(scope: scope),
        if (_opening) _OpenPronami(scope: scope, onClose: () => setState(() => _opening = false)),
      ],
    );
  }

  Widget _notOpen() => box(
        vs([
          const T('গ্রামবাসীর প্রণামীর তালিকা', w: 700),
          gapH(2),
          T('একবার খুললে নাম, ধার্য আর জমা এখানেই লিখবেন; প্রণামীর পাতা আর তহবিলের আয় নিজে থেকে মিলে যাবে। দুই জায়গায় আলাদা লিখতে হবে না।', s: 14, lh: 22.75, c: C.muted),
          gapH(12),
          Btn('প্রণামীর তালিকা খুলুন', r: 8, full: true, onTap: () => setState(() => _opening = true)),
        ]),
        bd: C.brandA(.35),
        bg: C.brandA(.05),
        r: 12,
        p: pa(16),
      );
}

/* ---------------- প্রণামীর তালিকা: অবস্থা ও সুপার অ্যাডমিনের নিয়ন্ত্রণ ---------------- */
class _LinkedCard extends StatefulWidget {
  const _LinkedCard({required this.scope, required this.c});

  final FundScope scope;
  final J c;

  @override
  State<_LinkedCard> createState() => _LinkedCardState();
}

class _LinkedCardState extends State<_LinkedCard> {
  bool _busy = false;

  Future<void> _show(J body, String ok) async {
    setState(() => _busy = true);
    try {
      await FundApi.pronamiShow(widget.scope.id, body);
      notifySuccess(ok);
      widget.scope.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlink() async {
    final done = await adminRun(
      title: 'প্রণামীর তালিকা আলাদা করবেন?',
      text: 'তালিকা ও জমা প্রণামীর পাতায় থেকে যাবে, শুধু এই তহবিলের হিসাবে আর আসবে না।',
      confirmText: 'আলাদা করুন',
      ok: 'আলাদা করা হয়েছে',
      fn: () => FundApi.unlinkPronami(widget.scope.id),
    );
    if (done) widget.scope.reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, scope = widget.scope, published = truthy(c['published']), current = truthy(c['current']);
    Widget admin(String label, VoidCallback tap, [Color? color]) => Btn.soft(label, r: 8, p: pd(14, 6), c: color, onTap: _busy ? null : tap);
    return box(
      vs([
        hs([
          Ic('lamp', c: C.brand),
          ex(T(str(c['title']), w: 700)),
          if (c['status'] == 'closed') pill('বন্ধ', bg: dl(tw('slate', 100), tw('slate', 500, .15)), c: dl(tw('slate', 600), tw('slate', 300)), p: pd(10, 2)),
          if (scope.member)
            pill(
                published ? (current ? 'প্রণামী পাতায় প্রথমে' : 'প্রণামী পাতায় দেখানো হচ্ছে') : 'প্রণামী পাতায় দেখানো হচ্ছে না',
                bg: tint(published ? 'emerald' : 'amber'),
                c: tone(published ? 'emerald' : 'amber', 700, 300),
                p: pd(10, 2),
              ),
        ], gap: 8),
        gapH(6),
        TR([
          sp('এই তালিকা প্রণামীর পাতার সাথে এক: এখানে বা সেখানে, যেখানেই লিখুন দুই জায়গায় একসাথে হালনাগাদ হয়। '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Tap(
              onTap: () => openLink(context, scope.member ? '/dashboard/pronami?tab=list&camp=${idOf(c)}' : '/pujacada'),
              child: T('প্রণামীর পাতা খুলুন', s: 14, lh: 22.75, w: 600, c: C.brand, deco: TextDecoration.underline),
            ),
          ),
        ], s: 14, lh: 22.75, c: C.muted),
        if (scope.manager)
          Padding(
            padding: po(t: 10),
            child: wr([
              Opacity(opacity: published ? 1 : .6, child: Btn.soft('শেয়ার', icon: 'link', iconSize: 15, p: pd(16, 8), onTap: () => sharePronami(c))),
              T(published ? 'গ্রামবাসীদের সাথে এই পূজার প্রণামীর পাতার লিংক শেয়ার করুন' : 'প্রণামী পাতায় দেখানো চালু হলে লিংক শেয়ার করা যাবে', s: 12, c: C.muted),
            ], gap: 8),
          ),
        if (truthy(scope.me['admin']))
          box(
            vs([
              hs([Ic('shield', size: 13, c: C.muted), T('সুপার অ্যাডমিন', s: 12, w: 600, c: C.muted)], gap: 4),
              wr([
                admin(published ? 'প্রণামী পাতা থেকে সরান' : 'প্রণামী পাতায় দেখান', () => _show({'published': !published}, published ? 'প্রণামী পাতা থেকে সরানো হয়েছে' : 'প্রণামী পাতায় দেখানো হচ্ছে')),
                if (!current) admin('প্রণামী পাতায় প্রথমে দেখান', () => _show({'current': true}, 'এখন প্রণামী পাতায় এটিই প্রথমে খুলবে')),
                admin('আলাদা করুন', _unlink, tw('rose', 600)),
              ], gap: 8),
            ], gap: 8),
            mg: po(t: 12),
            p: po(t: 12),
            border: topLine(),
          ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 12,
      p: pa(16),
    );
  }
}

/// এই পূজার প্রণামীর পাতার লিংক শেয়ার
Future<void> sharePronami(J c) async {
  if (c['published'] == false) return notifyError('এই তালিকা প্রণামী পাতায় দেখানো হচ্ছে না; সুপার অ্যাডমিন চালু করলে শেয়ার করা যাবে');
  final title = '${truthy(c['title']) ? c['title'] : 'পূজার প্রণামী'} · প্রণামীর তালিকা';
  await Share.share('$title — কে কত দিয়েছেন, কত বাকি\n${AppConfig.websiteUrl}/pujacada/${idOf(c)}', subject: title);
}

/* ---------------- প্রণামীর তালিকা খোলা ---------------- */
class _OpenPronami extends StatefulWidget {
  const _OpenPronami({required this.scope, required this.onClose});

  final FundScope scope;
  final VoidCallback onClose;

  @override
  State<_OpenPronami> createState() => _OpenPronamiState();
}

class _OpenPronamiState extends State<_OpenPronami> {
  String _mode = 'village', _names = villageNames.join('\n'), _from = '';
  List<J>? _camps;
  bool _amounts = true, _publish = true, _busy = false;

  @override
  void initState() {
    super.initState();
    FundApi.campaigns().catchError((_) => <J>[]).then((c) {
      if (!mounted) return;
      setState(() {
        _camps = c;
        _from = c.isEmpty ? '' : idOf(c.first);
      });
    });
  }

  int get _year => _eventYear(widget.scope.event);

  /// যুক্ত করা যায় শুধু এই বছরের, খোলা, অন্য কোনো তহবিলে যুক্ত নয় এমন তালিকা
  List<J> get _linkable => [for (final c in _camps ?? const <J>[]) if (numOf(c['year']) == _year && c['status'] != 'closed' && !truthy(c['fund'])) c];

  void _pick(String m) => setState(() {
        _mode = m;
        final list = m == 'link' ? _linkable : _camps ?? const <J>[];
        if (!list.any((c) => idOf(c) == _from)) _from = list.isEmpty ? '' : idOf(list.first);
      });

  Future<void> _save(List<String> lines, bool admin) async {
    setState(() => _busy = true);
    try {
      final r = await FundApi.openPronami(widget.scope.id, {
        ...switch (_mode) {
          'link' => {'campaignId': _from},
          'copy' => {'copyFrom': _from, 'copyAmounts': _amounts},
          'village' => {'names': lines},
          _ => const <String, Object>{},
        },
        if (admin && _mode != 'link') ...{'published': _publish, 'current': _publish},
      });
      notifySuccess('“${truthy(r['title']) ? r['title'] : 'প্রণামীর তালিকা'}” খোলা হয়েছে');
      widget.scope.reload();
      widget.onClose();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope, admin = truthy(scope.me['admin']);
    final own = maps(scope.data['pledges']).where((p) => !truthy(p['linked'])).length;
    final lines = [
      for (final x in _names.split('\n'))
        if (x.replaceFirst(RegExp(r'[=,].*$'), '').trim().isNotEmpty) x.replaceFirst(RegExp(r'[=,].*$'), '').trim(),
    ];
    final fromList = _mode == 'copy' || _mode == 'link';
    final choices = _mode == 'link' ? _linkable : _camps ?? const <J>[];
    return Sheet(
      onClose: widget.onClose,
      title: 'প্রণামীর তালিকা খুলুন',
      footer: Btn(_busy ? 'খোলা হচ্ছে…' : 'তালিকা খুলুন', full: true, p: pd(24, 12), onTap: _busy || (fromList && _from.isEmpty) || (_mode == 'village' && lines.isEmpty) ? null : () => _save(lines, admin)),
      child: vs([
        TR([
          sp('তালিকার নাম হবে '),
          b(str(scope.event['title']), c: C.ink),
          sp('।${own > 0 ? ' এই তহবিলে আগে লেখা ${bn(own)}টি ধার্য নামও তালিকায় চলে যাবে।' : ''}'),
        ], s: 14, lh: 22.75, c: C.muted),
        gapH(12),
        vs([
          for (final (k, title, text) in [
            ('village', 'গ্রামবাসীর নাম দিয়ে শুরু', '${bn(villageNames.length)} জনের নাম আগে থেকে বসানো; নিচে বাদ দিন বা যোগ করুন'),
            ('copy', 'আগের তালিকা থেকে নাম ও ধার্য', 'শুধু নাম আর ধার্য টাকা আসবে, জমা শূন্য থেকে; আগের তালিকা যেমন আছে তেমনই থাকবে'),
            if (_linkable.isNotEmpty) ('link', 'প্রণামীর পাতায় খোলা ${bnDigits(_year)} সালের তালিকা', 'এই বছরের জন্য প্রণামীর পাতায় আগেই তালিকা খোলা থাকলে সেটিই এখানে আসবে'),
            ('empty', 'খালি তালিকা', 'নাম পরে একে একে যোগ করবেন'),
          ])
            Tap(
              onTap: () => _pick(k),
              child: box(
                hs([
                  Padding(
                    padding: po(t: 4),
                    child: box(_mode == k ? Center(child: box(null, w: 8, h: 8, r: 9, bg: C.solid)) : null, w: 16, h: 16, r: 99, bd: _mode == k ? C.solid : C.muted, bw: 1.4),
                  ),
                  ex(vs([T(title, s: 14, w: 600), T(text, s: 12, c: C.muted)])),
                ], gap: 12, x: top),
                bd: _mode == k ? C.solid : C.line,
                bg: _mode == k ? C.brandA(.06) : null,
                r: 12,
                p: pa(12),
              ),
            ),
        ], gap: 8),
        if (_mode == 'village')
          Padding(
            padding: po(t: 12),
            child: field('নামগুলো (প্রতি লাইনে একজন) · ${bn(lines.length)} জন', Input(value: _names, lines: 9, style: ts(14), onChanged: (v) => setState(() => _names = v))),
          ),
        if (fromList) ...[
          gapH(12),
          Lbl(_mode == 'copy' ? 'কোন তালিকা থেকে নাম আনবেন' : 'কোন তালিকা যুক্ত করবেন'),
          if (_camps == null)
            const Skel(h: 44, r: 8)
          else if (choices.isEmpty)
            T('আগে কোনো প্রণামীর তালিকা নেই।', s: 14, c: C.muted)
          else
            Pick(value: _from, hint: 'তালিকা খুঁজুন', onChange: (v) => setState(() => _from = v), options: [for (final c in choices) Opt(str(c['title']), value: idOf(c), hint: c['status'] == 'closed' ? 'বন্ধ' : '')]),
          if (_mode == 'copy') Padding(padding: po(t: 8), child: Check(value: _amounts, label: 'ধার্য টাকাও আনুন (পরে বদলানো যাবে)', onChange: (v) => setState(() => _amounts = v))),
        ],
        if (admin && _mode != 'link')
          box(
            Check(
              value: _publish,
              onChange: (v) => setState(() => _publish = v),
              child: vs([const T('প্রণামী পাতায় সবাইকে দেখান', s: 14, w: 700), T('প্রণামী পাতায় এটিই প্রথমে খুলবে। না দিলে শুধু তহবিলের টিম দেখবে; পরে চালু করা যায়।', s: 12, c: C.muted)]),
            ),
            mg: po(t: 12),
            bd: C.line,
            r: 12,
            p: pa(12),
          ),
      ]),
    );
  }
}
