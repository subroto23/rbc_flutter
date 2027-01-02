import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/history.dart';
import 'package:rbc_flutter_professional/features/fund/people_picker.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:share_plus/share_plus.dart';

/// কমিটি ও টিম সবাই দেখেন; ম্যানেজার তথ্য, টিম ও কমিটি বদলাতে পারেন।
class TeamPanel extends StatelessWidget {
  const TeamPanel({super.key, required this.scope});

  final FundScope scope;

  @override
  Widget build(BuildContext context) {
    final event = scope.event;
    final committee = maps(event['committee']), former = maps(event['formerTeam']);
    Widget person(J p, String role, Color bg, Color c, [Color? text]) => wr([
          pill(role, bg: bg, c: c, p: pd(8, 2)),
          T(truthy(p['name']) ? str(p['name']) : '—', s: 14, c: text),
          if (truthy(p['username'])) T('@${p['username']}', s: 12, c: C.muted, mono: true),
        ], gap: 8);
    return vs([
      CardBox(
        title: 'পূজা / অনুষ্ঠান কমিটি',
        child: vs([
          if (committee.isNotEmpty && isOpenPage(event))
            box(
              hs([
                ex(T('কমিটির তালিকা সবাই দেখতে পারেন, লগইন ছাড়াও (ফোন নম্বর ছাড়া)।', s: 14)),
                Btn.soft('খোলা পাতা', s: 13, r: 8, p: pd(12, 6), onTap: () => openLink(context, '/suchi/${scope.id}#committee')),
                Btn('শেয়ার', s: 13, r: 8, p: pd(12, 6), onTap: () => Share.share('${event['title']} · কমিটি\n${AppConfig.websiteUrl}/suchi/${scope.id}#committee')),
              ], gap: 8),
              mg: po(b: 12),
              bg: C.lineA(.35),
              r: 8,
              p: pd(12, 8),
            ),
          if (truthy(event['description'])) Padding(padding: po(b: 12), child: T(str(event['description']), s: 14, c: C.muted)),
          if (committee.isEmpty) T('কমিটির তালিকা দেওয়া হয়নি।', s: 14, c: C.muted),
          grid([
            for (final c in committee)
              box(
                vs([
                  T(truthy(c['post']) ? str(c['post']) : 'সদস্য', s: 13, lh: 17.9, c: C.accent),
                  gapH(2),
                  T(str(c['name']), s: 16, lh: 22),
                  if (truthy(c['phone']) && scope.member) Padding(padding: po(t: 4), child: T(str(c['phone']), s: 12, c: C.muted)),
                ]),
                bd: C.line,
                r: 8,
                p: pd(12, 10),
              ),
          ]),
          Padding(padding: po(t: 20, b: 8), child: const T('হিসাব পরিচালনা', s: 14, w: 700)),
          vs([
            for (final p in maps(event['managers'])) person(p, 'ম্যানেজার', tint('emerald'), tone('emerald', 700, 300)),
            for (final p in maps(event['assistants'])) person(p, 'সহকারী', tint('sky'), tone('sky', 700, 300)),
          ], gap: 6),
          if (former.isNotEmpty) ...[
            Padding(padding: po(t: 16, b: 8), child: TR([sp('আগের টিম '), sp('(হিসাব আগের মতোই আছে)', w: 400)], s: 14, w: 700, c: C.muted)),
            vs([for (final p in former) person(p, 'আগে ${p['role'] == 'manager' ? 'ম্যানেজার' : 'সহকারী'}', dl(tw('slate', 100), tw('slate', 500, .15)), dl(tw('slate', 600), tw('slate', 300)), C.muted)], gap: 6),
          ],
        ]),
      ),
      if (scope.manager) CardBox(title: 'ইভেন্টের তথ্য ও টিম', child: _TeamForm(key: ValueKey('${event['_id']}${event['updatedAt']}'), scope: scope)),
      CardBox(title: 'ইভেন্টের পরিবর্তনের ইতিহাস', child: History(event['history'])),
    ], gap: 16);
  }
}

class _TeamForm extends StatefulWidget {
  const _TeamForm({super.key, required this.scope});

  final FundScope scope;

  @override
  State<_TeamForm> createState() => _TeamFormState();
}

class _TeamFormState extends State<_TeamForm> {
  late final J event = widget.scope.event;
  late final J f = {
    for (final k in ['title', 'description', 'place', 'startDate', 'endDate', 'openingHolder']) k: str(event[k]),
    'status': truthy(event['status']) ? event['status'] : 'active',
    'visibility': truthy(event['visibility']) ? event['visibility'] : 'public',
    'openingBalance': event['openingBalance'] == null ? '0' : plain(event['openingBalance']),
  };
  late List<J> _managers = maps(event['managers']), _assistants = maps(event['assistants']);
  late final List<J> _committee = [for (final c in maps(event['committee'])) {'name': str(c['name']), 'post': str(c['post']), 'phone': str(c['phone'])}];
  bool _busy = false;

  Future<void> _save() async {
    final managers = peopleToServer(_managers);
    if (managers.isEmpty) return notifyError('অন্তত একজন ম্যানেজার রাখুন');
    Object? key(J p) => truthy(p['username']) ? p['username'] : p['name'];
    final next = {for (final p in [..._managers, ..._assistants]) key(p)};
    final gone = [for (final p in [...maps(event['managers']), ...maps(event['assistants'])]) if (!next.contains(key(p))) p];
    if (gone.isNotEmpty) {
      final ok = await confirmAction(
        title: 'টিম থেকে বাদ দেবেন?',
        text: '${gone.map((p) => truthy(p['name']) ? p['name'] : '@${p['username']}').join(', ')}-কে টিম থেকে বাদ দিচ্ছেন। তাঁর লেখা সব হিসাব আগের মতোই থাকবে, তিনি “আগের টিম”-এ থাকবেন ও শুধু দেখতে পারবেন। তাঁর হাতে টাকা থাকলে বা লেখা অনুমোদনের অপেক্ষায় থাকলে আগে সেগুলো মেটাতে হবে।',
        confirmText: 'এগিয়ে যান',
      );
      if (!ok) return;
    }
    if (mounted) setState(() => _busy = true);
    try {
      await FundApi.updateEvent(widget.scope.id, {
        ...f,
        'openingBalance': numOf(f['openingBalance']),
        'managers': managers,
        'assistants': peopleToServer(_assistants),
        'committee': [for (final c in _committee) if (str(c['name']).trim().isNotEmpty) c],
      });
      notifySuccess('সংরক্ষিত');
      widget.scope.reload();
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _text(String key, String label, {int lines = 1, bool number = false}) =>
      field(label, Input(value: str(f[key]), lines: lines, number: number, allow: number ? moneyChars : null, onChanged: (v) => setState(() => f[key] = v)));

  @override
  Widget build(BuildContext context) {
    final campaign = mapOf(event['campaign']);
    final names = {for (final p in [..._managers, ..._assistants, ..._committee]) str(p['name'])}..remove('');
    return vs([
      _text('title', 'নাম'),
      _text('description', 'বিবরণ', lines: 2),
      hs([ex(_text('place', 'স্থান')), ex(_text('openingBalance', 'শুরুর জমা (৳)', number: true))], gap: 8),
      field('শুরুর টাকা কার কাছে আছে', Combo(value: str(f['openingHolder']), live: true, onChange: (v, _) => setState(() => f['openingHolder'] = v), options: opts(names), hint: 'যেমন: কোষাধ্যক্ষ বাদল দাস')),
      box(
        TR([
          sp('প্রণামীর তালিকা: '),
          campaign.isEmpty ? sp('এখনো খোলা হয়নি') : b(str(campaign['title']), c: C.ink),
          sp('। নাম, ধার্য আর জমা “চাঁদা” ট্যাবেই লিখুন; আগের বছরের তালিকা এখানে যুক্ত হয় না, শুধু নাম ও ধার্য আনা যায়।'),
        ], s: 12, lh: 19.5, c: C.muted),
        bg: C.lineA(.35),
        r: 8,
        p: pd(12, 8),
      ),
      hs([
        ex(field('শুরু', DateInput(value: str(f['startDate']), clear: true, onChanged: (v) => setState(() => f['startDate'] = v)))),
        ex(field('শেষ', DateInput(value: str(f['endDate']), clear: true, onChanged: (v) => setState(() => f['endDate'] = v)))),
      ], gap: 8),
      field('অবস্থা', Chips(value: str(f['status']), onChange: (v) => setState(() => f['status'] = v), options: eventStatus)),
      vs([
        field('কারা দেখতে পারবেন', Chips(value: str(f['visibility']), onChange: (v) => setState(() => f['visibility'] = v), options: {for (final v in fundVisibility) v[0]: v[1]})),
        gapH(6),
        T(fundVisibility.where((v) => v[0] == f['visibility']).firstOrNull?[2] ?? '', s: 12, lh: 19.5, c: C.muted),
      ]),
      field('ম্যানেজার (অনুমোদন দেবেন)', PeoplePicker(value: _managers, onChange: (v) => setState(() => _managers = v), others: _assistants, othersLabel: 'সহকারী', label: 'ম্যানেজার হিসেবে')),
      field('সহকারী (আয়-ব্যয় লিখবেন)', PeoplePicker(value: _assistants, onChange: (v) => setState(() => _assistants = v), others: _managers, othersLabel: 'ম্যানেজার', label: 'সহকারী হিসেবে')),
      box(
        TR([
          sp('ইউজারনেম দিয়ে খুঁজুন। কারো ইউজারনেম জানতে তাঁকে লগইন করে '),
          b('প্রোফাইল'),
          sp(' পাতা দেখতে বলুন। হিসাব বন্ধ করলে সহকারীরা আর লিখতে পারবেন না।\n'),
          b('টিম থেকে বাদ দিলে:'),
          sp(' তাঁর হাতের টাকা আগে “হস্তান্তর” করতে হয় আর অপেক্ষমাণ লেখা মেটাতে হয়, নইলে সিস্টেম বাদ দিতে দেবে না। বাদ দিলেও তাঁর লেখা সব হিসাব থেকে যায়।'),
        ], s: 12, lh: 19.5, c: C.muted),
        bg: C.lineA(.35),
        r: 8,
        p: pd(12, 8),
      ),
      vs([
        const Lbl('কমিটি'),
        vs([
          for (final c in _committee)
            box(
              vs([
                hs([
                  ex(Input(value: str(c['name']), hint: 'নাম', p: pd(16, 8), onChanged: (v) => setState(() => c['name'] = v))),
                  IconBtn(onTap: () => setState(() => _committee.remove(c)), size: 40, label: 'সরান', child: Ic('close', size: 15, c: tw('rose', 600))),
                ], gap: 8),
                Combo(value: str(c['post']), live: true, p: pd(16, 8), options: opts(committeePosts), hint: 'পদ (বাছুন বা নিজে লিখুন)', onChange: (v, _) => setState(() => c['post'] = v)),
                Input(value: str(c['phone']), hint: 'ফোন (ঐচ্ছিক)', phone: true, p: pd(16, 8), onChanged: (v) => setState(() => c['phone'] = v)),
              ], gap: 8),
              key: ObjectKey(c),
              bd: C.line,
              r: 8,
              p: pa(8),
            ),
        ], gap: 8),
        Tap(
          onTap: () => setState(() => _committee.add({'name': '', 'post': '', 'phone': ''})),
          child: Padding(padding: po(t: 8), child: T('+ কমিটিতে নাম যোগ', s: 14, w: 600, c: C.brand)),
        ),
      ]),
      Btn(_busy ? 'সংরক্ষণ হচ্ছে…' : 'সংরক্ষণ', onTap: _save, busy: _busy, r: 8),
    ], gap: 12);
  }
}
