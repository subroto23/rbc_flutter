import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/device_files.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/dash/activity.dart';
import 'package:rbc_flutter_professional/features/dash/content.dart';
import 'package:rbc_flutter_professional/features/dash/dues.dart';
import 'package:rbc_flutter_professional/features/dash/finance.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/members.dart';
import 'package:rbc_flutter_professional/features/dash/messages.dart';
import 'package:rbc_flutter_professional/features/dash/pronami_desk.dart';
import 'package:rbc_flutter_professional/features/dash/payslip.dart';
import 'package:rbc_flutter_professional/features/dash/profile.dart';
import 'package:rbc_flutter_professional/features/dash/server_address.dart';
import 'package:rbc_flutter_professional/features/dash/settings.dart';
import 'package:rbc_flutter_professional/features/dash/tools.dart';
import 'package:rbc_flutter_professional/features/dash/villagers.dart';
import 'package:rbc_flutter_professional/features/present/present_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:share_plus/share_plus.dart';

/*
 * ড্যাশবোর্ড: মূল পাতা (বিভাগের কার্ড) ও বিভাগের ভেতরে ট্যাব।
 */

typedef TabBuilder = Widget Function(Me me, void Function(String tab) go, Map<String, String> query);

/// যে ট্যাবগুলো নেটিভ
final _tabs = <String, TabBuilder>{
  '/dashboard/finance?earns': (_, __, ___) => FinanceList(earnKind),
  '/dashboard/finance?spends': (_, __, ___) => FinanceList(spendKind),
  '/dashboard/finance?add-earn': (_, __, ___) => AddEntry(earnKind),
  '/dashboard/finance?add-spend': (_, __, ___) => AddEntry(spendKind),
  '/dashboard/finance?puja': (_, __, ___) => const PujaForm(),
  '/dashboard/dues-center?overview': (_, __, ___) => const DuesOverview(),
  '/dashboard/dues-center?my': (_, __, ___) => const MyMonthly(),
  '/dashboard/dues-center?ledger': (me, go, _) => DuesLedger(me: me, go: go),
  '/dashboard/dues-center?new': (_, __, ___) => const NewDue(),
  '/dashboard/dues-center?monthly': (me, _, __) => MonthlyPay(me: me),
  '/dashboard/pronami?list': (me, _, q) => PronamiDesk(me: me, camp: q['camp'] ?? ''),
  '/dashboard/content?posts': (_, go, __) => PostsTab(go: go),
  '/dashboard/content?new-post': (me, _, __) => PostEditor(me: me),
  '/dashboard/content?events': (_, go, __) => EventsTab(go: go),
  '/dashboard/content?new-event': (_, __, ___) => const NewEvent(),
  '/dashboard/content?titles': (me, go, _) => TitlesTab(me: me, go: go),
  '/dashboard/content?new-title': (_, __, ___) => const NewTitle(),
  '/dashboard/members?users': (_, __, ___) => const UsersTab(),
  '/dashboard/members?roles': (_, __, ___) => const RolesTab(),
  '/dashboard/members?villagers': (me, _, __) => VillagersTab(me: me),
  '/dashboard/members?messages': (_, __, ___) => const MessagesTab(),
  '/dashboard/tools?notice': (_, __, ___) => const NoticeTab(),
  '/dashboard/tools?payslip': (_, __, ___) => const PayslipEditor(),
  '/dashboard/tools?history': (_, __, ___) => const DocumentsTab(),
  '/dashboard/tools?links': (_, __, ___) => const OldToolsTab(),
  '/dashboard/activity?all': (_, __, ___) => const ActivityTab(),
  '/dashboard/activity?finance': (_, __, ___) => const ActivityTab(finance: true),
  '/dashboard/activity?trash': (_, __, ___) => const TrashTab(),
  '/dashboard/settings?banners': (_, __, ___) => const BannersTab(),
  '/dashboard/settings?meet': (_, __, ___) => const MeetTab(),
  '/dashboard/settings?present': (_, __, ___) => const PresentSettingsTab(),
  '/dashboard/settings?server': (_, __, ___) => const ServerAddressTab(),
};

bool nativeHub(Hub h) => h.tabs.isNotEmpty && h.tabs.every((t) => _tabs.containsKey('${h.href}?${t.key}'));

/// "/dashboard/..." ঠিকানার নেটিভ পাতা; এখনো না থাকলে null
Widget? dashScreen(List<String> rest, Map<String, String> query) {
  if (rest.isEmpty) return const DashHome();
  if (rest.length == 1 && rest.first == 'profile') return const TvPrivate(child: ProfilePage());
  if (rest.length == 2 && rest.first == 'dues-update') return DueScreen(id: rest.last);
  if (rest.length == 1 && RegExp(r'^[0-9a-f]{24}$').hasMatch(rest.first)) return _Guarded(child: PostEditScreen(id: rest.first));
  final hit = findHub(rest.first);
  if (hit == null || !nativeHub(hit.$1)) return null;
  return HubScreen(hub: hit.$1, tab: query['tab'] ?? hit.$2, query: query);
}

/// লগইন ছাড়া ড্যাশবোর্ড নেই
class _Gate extends StatelessWidget {
  const _Gate({required this.child});

  final Widget Function() child;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    if (user == null) return const DashBody(children: [Nothing('ড্যাশবোর্ড দেখতে লগইন করুন', text: 'অ্যাপের প্রোফাইল থেকে লগইন করা যায়।')]);
    return child();
  }
}

/// সরাসরি ঠিকানায় খোলা পাতাও লগইন ছাড়া দেখায় না
class _Guarded extends StatelessWidget {
  const _Guarded({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => context.watch<AuthController>().user == null
      ? WebFrame(child: Column(children: [TopBar(title: 'ড্যাশবোর্ড', onBack: () => Navigator.maybePop(context)), ex(_Gate(child: () => const SizedBox.shrink()))]))
      : child;
}

/// মূল পাতার ভাগ: শিরোনাম → বিভাগগুলোর ঠিকানা। এখানে না থাকা বিভাগ শেষ ভাগে পড়ে।
const _groups = {
  'হিসাব ও টাকা': ['/dashboard/finance', '/dashboard/dues-center', '/fund', '/dashboard/pronami', '/present', pdfHref],
  'ক্লাব ও গ্রাম': ['/dashboard/content', '/dashboard/members', '/dashboard/tools'],
  'নিয়ন্ত্রণ': ['/dashboard/activity', '/dashboard/settings'],
};

/// ছোট নাম, যাতে টাইলে দুই লাইনেই ধরে
const _tileNames = {'/fund': 'ইভেন্ট তহবিল', '/present': 'প্রেজেন্টেশন', pdfHref: 'হিসাবের PDF', '/dashboard/activity': 'কে কী করেছে', '/dashboard/tools': 'নোটিশ ও টুলস'};

/// সবচেয়ে বেশি লাগে এমন কাজ: (ঠিকানা, ট্যাব, নাম, ছবি)
const _quick = [
  ('/dashboard/finance', 'add-earn', 'আয় যোগ', 'up'),
  ('/dashboard/finance', 'add-spend', 'ব্যয় যোগ', 'down'),
  ('/dashboard/dues-center', 'monthly', 'চাঁদা জমা', 'calendar'),
  ('/dashboard/dues-center', 'my', 'আমার চাঁদা', 'wallet'),
  ('/dashboard/dues-center', 'new', 'নতুন বকেয়া', 'ledger'),
  ('/dashboard/content', 'new-post', 'নতুন পোস্ট', 'pen'),
  ('/dashboard/content', 'new-event', 'নতুন উৎসব', 'lamp'),
  ('/dashboard/tools', 'notice', 'নোটিশ', 'edit'),
  ('/dashboard/members', 'messages', 'বার্তা পাঠান', 'mail'),
];

/// ড্যাশবোর্ডের মূল পাতা: পরিচয়, মোট হিসাব, দ্রুত কাজ, খোঁজা ও সব বিভাগ
class DashHome extends StatefulWidget {
  const DashHome({super.key});

  @override
  State<DashHome> createState() => _DashHomeState();
}

class _DashHomeState extends State<DashHome> {
  bool _pdf = false;
  String _q = '', _sumsFor = '';
  double? _earn, _spend;

  Future<void> _refresh() async {
    try {
      final me = await MeStore.load();
      await _sums(me);
    } catch (e) {
      notifyError(e);
    }
  }

  bool _canSee(Me me, String href, String tab) => hubs.any((h) => h.href == href && h.tabsFor(me).any((t) => t.key == tab));
  bool _money(Me me) => _canSee(me, '/dashboard/finance', 'earns') && _canSee(me, '/dashboard/finance', 'spends');

  Future<void> _sums(Me me) async {
    if (!_money(me)) return;
    Future<double> total(FinKind k) async => FinSum.of(mapOf(pageOf(await call('GET', '${k.path}/?page=1&limit=1'))['summary'])).total;
    try {
      final (earn, spend) = await (total(earnKind), total(spendKind)).wait;
      if (mounted) {
        setState(() {
          _earn = earn;
          _spend = spend;
        });
      }
    } catch (_) {
      // মোট না এলে ঘরে "—" থাকে; তালিকার পাতায় কারণ দেখা যায়
    }
  }

  Future<void> _open(String href, [String tab = '']) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (href == pdfHref) return setState(() => _pdf = true);
    if (href == '/present') return Navigator.push<void>(context, MaterialPageRoute(builder: (_) => const PresentPage()));
    await openLink(context, tab.isEmpty ? href : '$href?tab=$tab');
    // ফিরে এলে নতুন যোগ করা টাকা মোটে ধরা পড়ে
    final me = MeStore.now.value;
    if (mounted && me != null && href == '/dashboard/finance') await _sums(me);
  }

  Widget _hello(Me me) {
    final photo = context.watch<AuthController>().user?.photo ?? '', name = me.name.isEmpty ? 'সদস্য' : me.name;
    return Tap(
      onTap: () => _open('/dashboard/profile'),
      label: 'প্রোফাইল',
      child: Container(
        padding: pa(16),
        decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3742FA), Color(0xFF6A3DE8)]), borderRadius: BorderRadius.circular(20)),
        child: hs([
          photo.isEmpty ? avatar(name, size: 52, s: 20, bg: Colors.white24, c: Colors.white) : ClipOval(child: SizedBox(width: 52, height: 52, child: FitImage(photo))),
          ex(vs([
            T(name, s: 18, lh: 25, w: 700, c: Colors.white, max: 1),
            T(joinParts([roleLabels[me.role] ?? me.role, ...me.customRoles]), s: 13, c: Colors.white70, max: 1),
          ])),
          const Ic('arrowRight', size: 18, c: Colors.white70),
        ], gap: 14),
      ),
    );
  }

  Widget _sum(String label, double? v, Color tone, String icon, String tab) => Tap(
        onTap: () => _open('/dashboard/finance', tab),
        label: label,
        child: panel(
          hs([
            iconBox(icon, size: 36, icon_: 17, r: 12, bg: tone.withValues(alpha: .12), c: tone),
            ex(vs([T(label, s: 12, c: C.muted), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: T(v == null ? '—' : taka(v), s: 16, w: 700))])),
          ], gap: 10),
          p: pa(12),
        ),
      );

  Widget _group(String title, Widget child) => Padding(padding: po(t: 22), child: vs([T(title, s: 15, w: 700), child], gap: 12));

  Widget _shortcut((String, String, String, String) q) => Tap(
        onTap: () => _open(q.$1, q.$2),
        child: vs([
          Center(child: box(Center(child: Ic(q.$4, size: 21, c: C.brand)), w: 52, h: 52, r: 18, bg: C.brandA(.1))),
          T(q.$3, s: 12, lh: 16, w: 600, max: 2, align: TextAlign.center),
        ], gap: 7),
      );

  Widget _tile(Hub h) => Tap(
        onTap: () => _open(h.href),
        child: panel(
          SizedBox(
            height: 86,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Ic(h.icon, size: 26, c: C.brand),
              gapH(9),
              T(_tileNames[h.href] ?? h.label, s: 13, lh: 17, w: 600, max: 2, align: TextAlign.center),
            ]),
          ),
          p: pd(6, 8),
        ),
      );

  /// নাম লিখলে সরাসরি কাজটির পাতা
  Widget _found(Me me) {
    final q = _q.trim().toLowerCase();
    final hits = [
      for (final h in hubs)
        if (h.open(me)) ...[
          if ('${h.label} ${h.roles == null || h.roles!.contains(me.role) ? h.hint : ''}'.toLowerCase().contains(q)) (h, null),
          for (final t in h.tabsFor(me))
            if ('${t.label} ${t.short ?? ''}'.toLowerCase().contains(q)) (h, t),
        ],
    ];
    if (hits.isEmpty) return const Nothing('এই নামে কিছু পাওয়া যায়নি', text: 'অন্য শব্দ লিখে দেখুন, যেমন: আয়, বকেয়া, নোটিশ।');
    return rowsCard([
      for (final (h, t) in hits)
        Tap(
          onTap: () => _open(h.href, t?.key ?? ''),
          child: Padding(
            padding: pd(14, 12),
            child: hs([iconBox(t?.icon ?? h.icon, size: 38, icon_: 18, r: 12, bg: C.brandA(.1), c: C.brand), ex(vs([T(t?.label ?? h.label, s: 15, w: 600), if (t != null) T(h.label, s: 12, c: C.muted)])), Ic('arrowRight', size: 15, c: C.muted)], gap: 12),
          ),
        ),
    ]);
  }

  Widget _body(Me me) {
    if (_sumsFor != me.id) {
      _sumsFor = me.id;
      _earn = _spend = null;
      _sums(me);
    }
    final open = [for (final h in hubs) if (h.href != '/dashboard/profile' && h.open(me)) h];
    final quick = [for (final q in _quick) if (_canSee(me, q.$1, q.$2)) q].take(8).toList();
    final known = _groups.values.expand((x) => x).toSet();
    return DashBody(onRefresh: _refresh, children: [
      _hello(me),
      if (_money(me)) ...[gapH(12), grid([_sum('মোট আয়', _earn, C.success, 'up', 'earns'), _sum('মোট ব্যয়', _spend, C.danger, 'down', 'spends')], gap: 12)],
      if (open.isNotEmpty) ...[gapH(16), Input(value: _q, hint: 'কী করতে চান? যেমন: বকেয়া, নোটিশ', onChanged: (v) => setState(() => _q = v), lead: Padding(padding: po(l: 14), child: Ic('search', size: 17, c: C.muted)))],
      if (_q.trim().isNotEmpty) ...[gapH(16), _found(me)] else ...[
        if (quick.isNotEmpty) _group('দ্রুত কাজ', grid([for (final q in quick) _shortcut(q)], cols: 4, gap: 10)),
        for (final (i, g) in _groups.entries.indexed)
          if ([for (final h in open) if (g.value.contains(h.href) || i == _groups.length - 1 && !known.contains(h.href)) h] case final list when list.isNotEmpty) _group(g.key, grid([for (final h in list) _tile(h)], cols: 3, gap: 10)),
        if (open.isEmpty) ...[gapH(20), const Nothing('আপনার অ্যাকাউন্ট চালু আছে', text: 'উপরে চাপ দিয়ে নাম, ছবি ও ইউজারনেম বদলানো যায়। ক্লাবের কাজের অংশ অ্যাডমিন রোল দিলে এখানে আসবে।')],
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => Column(children: [
            TopBar(title: 'ড্যাশবোর্ড', onBack: () => Navigator.maybePop(context)),
            ex(_Gate(child: () => WithMe(fresh: true, builder: (_, me) => _body(me)))),
            if (_pdf) PdfSheet(onClose: () => setState(() => _pdf = false)),
          ]),
        ),
      );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => Column(children: [
            TopBar(title: 'প্রোফাইল', onBack: () => Navigator.maybePop(context)),
            ex(_Gate(child: () => WithMe(builder: (_, me) => DashProfile(key: ValueKey(me.id), me: me)))),
          ]),
        ),
      );
}

/// NID, ফোন, ই-মেইল বা পাসওয়ার্ড থাকা বিভাগ ও ট্যাব: অ্যাপ টিভিতে দেখানোর সময় ঢাকা থাকে
const _private = {'/dashboard/members', '/dashboard/activity', '/dashboard/settings?meet', '/dashboard/tools?history'};

Widget _tvSafe(String path, Widget tab) =>
    _private.contains(path) || _private.contains(path.split('?').first) ? TvPrivate(compact: true, child: tab) : tab;

/// বিভাগের পাতা: নিচের বারে তালিকাগুলো, "যোগ করুন" বোতামে ফর্মগুলো
class HubScreen extends StatefulWidget {
  const HubScreen({super.key, required this.hub, this.tab = '', this.query = const {}});

  final Hub hub;
  final String tab;
  final Map<String, String> query;

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> {
  late String _tab = widget.tab;

  /// ফর্ম যে তালিকা থেকে খোলা; Back চাপলে সেখানে ফেরে
  String? _from;
  bool _adding = false;

  void _go(String tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _from = null;
      _tab = tab;
    });
  }

  void _add(DashTab form, String from) => setState(() {
        _adding = false;
        _from = from;
        _tab = form.key;
      });

  Widget _nav(List<DashTab> views, DashTab on) => box(
        hs([
          for (final t in views)
            ex(Tap(
              onTap: () => _go(t.key),
              label: t.label,
              child: Padding(
                padding: po(t: 7, b: 6),
                child: vs([
                  Center(child: box(Center(child: Ic(t.icon, size: 19, c: t == on ? C.brand : C.muted)), w: 54, h: 29, r: 15, bg: t == on ? C.brandA(.13) : null)),
                  T(t.short ?? t.label, s: 11.5, lh: 16, w: t == on ? 700 : 500, c: t == on ? C.brand : C.muted, max: 1, align: TextAlign.center),
                ], gap: 3),
              ),
            )),
        ]),
        bg: C.surface,
        border: topLine(),
        p: po(l: 6, r: 6, b: MediaQuery.paddingOf(context).bottom),
      );

  Widget _plus(List<DashTab> forms, DashTab on) => Positioned(
        right: 16,
        bottom: 16,
        child: Tap(
          onTap: () => forms.length == 1 ? _add(forms.first, on.key) : setState(() => _adding = true),
          child: box(hs([const Ic('plus', size: 18, c: Colors.white), T(forms.length == 1 ? forms.first.label : 'যোগ করুন', s: 15, w: 700, c: Colors.white)], gap: 8, min: true), bg: C.solid, r: 18, p: pd(18, 14), shadow: shadowLg),
        ),
      );

  Widget _choose(List<DashTab> forms, DashTab on) => Sheet(
        onClose: () => setState(() => _adding = false),
        title: 'কী যোগ করবেন?',
        child: vs([
          for (final f in forms)
            Tap(
              onTap: () => _add(f, on.key),
              child: box(hs([iconBox(f.icon, size: 42, icon_: 19, r: 13, bg: C.brandA(.1), c: C.brand), ex(T(f.label, s: 16, w: 600)), Ic('arrowRight', size: 16, c: C.muted)], gap: 12), bd: C.line, r: 16, p: pa(12)),
            ),
        ], gap: 10),
      );

  Widget _page(BuildContext context, Me? me) {
    final h = widget.hub, tabs = me == null ? const <DashTab>[] : h.tabsFor(me);
    final forms = [for (final t in tabs) if (t.form) t], lists = [for (final t in tabs) if (!t.form) t];
    // শুধু যোগ করার অনুমতি থাকলে ফর্মগুলোই নিচের বারে থাকে
    final views = lists.isEmpty ? forms : lists;
    final on = tabs.where((t) => t.key == _tab).firstOrNull ?? views.firstOrNull;
    final listed = on != null && views.contains(on);
    // নিচ থেকে খোলা ফর্মের Back তালিকায় ফেরে
    return BackLayer(
      open: _from != null,
      onBack: () => _go(_from ?? ''),
      child: Column(children: [
        TopBar(title: on?.label ?? h.label, subtitle: on == null || on.label == h.label ? null : h.label, onBack: () => Navigator.maybePop(context)),
        ex(on == null
            ? const DashBody(children: [Nothing('এই অংশ দেখার অনুমতি নেই', text: 'আপনার রোলের জন্য এখানে কোনো বিভাগ নেই।')])
            : Stack(children: [
                Positioned.fill(child: KeyedSubtree(key: ValueKey(on.key), child: _tvSafe('${h.href}?${on.key}', _tabs['${h.href}?${on.key}']!(me!, _go, widget.query)))),
                if (listed && lists.isNotEmpty && forms.isNotEmpty) _plus(forms, on),
                if (_adding) _choose(forms, on),
              ])),
        if (listed && views.length > 1) _nav(views, on),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => context.watch<AuthController>().user == null
              ? Column(children: [TopBar(title: widget.hub.label, onBack: () => Navigator.maybePop(context)), ex(_Gate(child: () => const SizedBox.shrink()))])
              : WithMe(
                  waiting: (child) => Column(children: [TopBar(title: widget.hub.label, onBack: () => Navigator.maybePop(context)), ex(child)]),
                  builder: _page,
                ),
        ),
      );
}

/// হিসাবের PDF: ক্লাব, গ্রাম বা দুটো মিলিয়ে (সার্ভার তৈরি করে)
class PdfSheet extends StatefulWidget {
  const PdfSheet({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  State<PdfSheet> createState() => _PdfSheetState();
}

class _PdfSheetState extends State<PdfSheet> {
  static const _kinds = [
    ('rbc', 'শুধু ক্লাবের হিসাব', 'ক্লাবের', 'ক্লাবের আয়, ব্যয় (ব্যাংকে জমাসহ) ও সারাংশ', 'users'),
    ('village', 'শুধু গ্রামের হিসাব', 'গ্রামের', 'গ্রামের আয়, ব্যয় ও সারাংশ', 'home'),
    ('all', 'ক্লাব ও গ্রাম মিলিয়ে', 'ক্লাব ও গ্রামের', 'সব হিসাব একসাথে, শেষে দুটো আলাদা করেও', 'book'),
  ];

  String _busy = '';

  Future<void> _get((String, String, String, String, String) kind) async {
    setState(() => _busy = kind.$1);
    try {
      final r = await ApiClient.instance.dio.get<List<int>>('/api/v1/pdv-csv-generate/pdf', queryParameters: {'cat': kind.$1}, options: Options(responseType: ResponseType.bytes, receiveTimeout: const Duration(seconds: 90)));
      final name = '${niceFileName('${kind.$3} আয়-ব্যয়ের হিসাব')}.pdf';
      final file = await File('${(await getTemporaryDirectory()).path}/rbc-accounts-${kind.$1}.pdf').writeAsBytes(r.data!);
      if (await DeviceFiles.saveToDownloads(file, name, 'application/pdf') != null) {
        notifySuccess('PDF Downloads-এ নামানো হয়েছে');
      } else {
        await Share.shareXFiles([XFile(file.path, mimeType: 'application/pdf')], subject: name);
      }
      if (mounted) widget.onClose();
    } on DioException catch (e) {
      // বাইট চাওয়ায় সার্ভারের কারণের লেখা পড়া যায় না
      notifyError(e.response?.statusCode == 403 ? 'এই হিসাব নামানোর অনুমতি আপনার নেই' : e.response?.statusCode == 429 ? 'অনেকবার নামানো হয়েছে, এক মিনিট পর আবার চেষ্টা করুন' : ApiClient.messageFrom(e));
    } catch (e) {
      notifyError(e);
    } finally {
      if (mounted) setState(() => _busy = '');
    }
  }

  @override
  Widget build(BuildContext context) => Sheet(
        onClose: widget.onClose,
        title: 'আয়-ব্যয়ের হিসাব (PDF)',
        child: vs([
          T('কোন হিসাবের PDF চান? ভেতরে আগে আয়, তারপর ব্যয়, শেষে সারাংশ থাকবে।', s: 14, c: C.muted),
          for (final k in _kinds)
            Tap(
              onTap: _busy.isNotEmpty ? null : () => _get(k),
              child: box(
                hs([
                  iconBox(k.$5, bg: C.brandA(.1), c: C.brand, size: 42, icon_: 20),
                  ex(vs([T(k.$2, s: 16, w: 600), T(k.$4, s: 12, c: C.muted)])),
                  _busy == k.$1 ? const Spin() : Ic('download', size: 18, c: C.brand),
                ], gap: 12),
                bd: C.line,
                bw: 2,
                r: 16,
                p: pa(14),
              ),
            ),
        ], gap: 10),
      );
}
