import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/device_files.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/dash/activity.dart';
import 'package:rbc_flutter_professional/features/dash/content.dart';
import 'package:rbc_flutter_professional/features/dash/dues.dart';
import 'package:rbc_flutter_professional/features/dash/finance.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/members.dart';
import 'package:rbc_flutter_professional/features/dash/messages.dart';
import 'package:rbc_flutter_professional/features/dash/pronami_desk.dart';
import 'package:rbc_flutter_professional/features/dash/server_address.dart';
import 'package:rbc_flutter_professional/features/dash/settings.dart';
import 'package:rbc_flutter_professional/features/dash/villagers.dart';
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

class DashHome extends StatefulWidget {
  const DashHome({super.key});

  @override
  State<DashHome> createState() => _DashHomeState();
}

class _DashHomeState extends State<DashHome> {
  bool _pdf = false;

  Future<void> _refresh() async {
    try {
      await MeStore.load();
    } catch (e) {
      notifyError(e);
    }
  }

  void _open(Hub h, [String tab = '']) {
    if (h.href == pdfHref) return setState(() => _pdf = true);
    openLink(context, tab.isEmpty ? h.href : '${h.href}?tab=$tab');
  }

  Widget _card(Hub h, Me me) {
    final tabs = h.tabsFor(me);
    return box(
      vs([
        Tap(
          onTap: () => _open(h),
          child: Padding(
            padding: pa(16),
            child: hs([
              iconBox(h.icon, size: 48, icon_: 20, r: 16, bg: C.brandA(.1), c: C.brand),
              ex(vs([T(h.label, s: 17, lh: 26, w: 700), if (h.hint.isNotEmpty) T(h.hint, s: 12, lh: 18, c: C.muted, max: 1)])),
              Ic(h.href == pdfHref ? 'download' : 'arrowRight', size: 16, c: C.muted),
            ], gap: 16),
          ),
        ),
        if (tabs.length > 1)
          Padding(
            padding: po(l: 16, r: 16, b: 16),
            child: Container(
              padding: po(t: 14),
              decoration: BoxDecoration(border: topLine()),
              child: wr([for (final t in tabs) Tap(onTap: () => _open(h, t.key), child: chip(t.label, 'muted'))], gap: 8),
            ),
          ),
      ]),
      bg: C.surface,
      bd: C.line,
      r: 16,
      shadow: shadowSm,
    );
  }

  Widget _body(Me me) => DashBody(onRefresh: _refresh, children: [
        T('স্বাগতম', s: 14, c: C.muted),
        hs([
          ex(pageTitle(me.name.isEmpty ? 'সদস্য' : me.name)),
          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 180), child: wr([chip(roleLabels[me.role] ?? me.role, 'accent'), for (final r in me.customRoles) chip(r)], gap: 6, m: WrapAlignment.end)),
        ], gap: 8),
        gapH(28),
        vs([for (final h in hubs) if (h.open(me)) _card(h, me)], gap: 16),
      ]);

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

/// বিভাগের পাতা: উপরে ট্যাব, নিচে বাছাই করা ট্যাবের কাজ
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
  final _active = GlobalKey();

  void _go(String tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  String _shown = '';

  /// বাছাই করা ট্যাব সব সময় চোখের সামনে থাকে
  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _active.currentContext;
        if (c != null) Scrollable.ensureVisible(c, alignment: .5, duration: const Duration(milliseconds: 200));
      });

  Widget _bar(List<DashTab> tabs, DashTab on) {
    if (_shown != on.key) _reveal();
    _shown = on.key;
    return box(
        hScroll([
          for (final t in tabs)
            Tap(
              key: t == on ? _active : null,
              onTap: () => _go(t.key),
              child: Container(
                padding: po(l: 12, r: 12, t: 12, b: 10),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t == on ? C.brand : Colors.transparent, width: 2))),
                child: hs([Ic(t.icon, size: 16, c: t == on ? C.brand : C.muted), T(t.label, s: 14, w: 600, c: t == on ? C.brand : C.muted)], gap: 8, min: true),
              ),
            ),
        ], gap: 4, p: pd(4)),
        bg: C.surface2,
        border: bottomLine(),
      );
  }

  Widget _body(Me me) {
    final h = widget.hub, tabs = h.tabsFor(me);
    if (tabs.isEmpty) return const DashBody(children: [Nothing('এই অংশ দেখার অনুমতি নেই', text: 'আপনার রোলের জন্য এখানে কোনো বিভাগ নেই।')]);
    final on = tabs.where((t) => t.key == _tab).firstOrNull ?? tabs.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (tabs.length > 1) _bar(tabs, on),
      ex(KeyedSubtree(key: ValueKey(on.key), child: _tabs['${h.href}?${on.key}']!(me, _go, widget.query))),
    ]);
  }

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(
          builder: (context) => Column(children: [
            TopBar(title: widget.hub.label, subtitle: 'ড্যাশবোর্ড', onBack: () => Navigator.maybePop(context)),
            ex(_Gate(child: () => WithMe(builder: (_, me) => _body(me)))),
          ]),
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
