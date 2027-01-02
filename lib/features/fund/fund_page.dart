import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/fund/admin_tools.dart';
import 'package:rbc_flutter_professional/features/fund/cash_tab.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/dashboard.dart';
import 'package:rbc_flutter_professional/features/fund/entries_tab.dart';
import 'package:rbc_flutter_professional/features/fund/entry_sheet.dart';
import 'package:rbc_flutter_professional/features/fund/fund_list.dart';
import 'package:rbc_flutter_professional/features/fund/guide.dart';
import 'package:rbc_flutter_professional/features/fund/items_tab.dart';
import 'package:rbc_flutter_professional/features/fund/plan_tab.dart';
import 'package:rbc_flutter_professional/features/fund/pledges_tab.dart';
import 'package:rbc_flutter_professional/features/fund/questions.dart';
import 'package:rbc_flutter_professional/features/fund/report_tab.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/fund/team_panel.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

const _tabs = [
  ('home', 'ড্যাশবোর্ড', 'grid'),
  ('entries', 'লেনদেন', 'ledger'),
  ('items', 'ফর্দ', 'list'),
  ('pledges', 'চাঁদা', 'users'),
  ('plan', 'আয়োজন', 'calendar'),
  ('cash', 'ক্যাশ ও বাকি', 'wallet'),
  ('report', 'রিপোর্ট', 'doc'),
  ('review', 'অনুমোদন', 'check'),
  ('questions', 'প্রশ্ন ও জবাব', 'chat'),
  ('team', 'কমিটি', 'shield'),
  ('help', 'নির্দেশিকা', 'book'),
];
const _bottom = {'home', 'entries', 'items', 'pledges'};

/// একটি পূজা বা অনুষ্ঠানের তহবিল: সবাই লাইভ দেখেন, টিম লেখে, ম্যানেজার অনুমোদন দেন।
class FundPage extends StatelessWidget {
  const FundPage({super.key, required this.id, this.tab = '', this.question = ''});

  /// [question]: নোটিফিকেশনে চেপে এলে যে প্রশ্নটি খুলবে
  final String id, tab, question;

  @override
  Widget build(BuildContext context) => WebFrame(child: _FundBody(id: id, tab: tab, question: question));
}

class _FundBody extends StatefulWidget {
  const _FundBody({required this.id, required this.tab, required this.question});

  final String id, tab, question;

  @override
  State<_FundBody> createState() => _FundBodyState();
}

class _FundBodyState extends State<_FundBody> with WidgetsBindingObserver {
  /// শেষবার দেখা হিসাব: পাতা খুললেই সঙ্গে সঙ্গে দেখা যায়, নতুন তথ্য পেছনে এসে বসে।
  static Map<String, J> get _cache => ApiClient.instance.cache.pages;

  late final _auth = context.read<AuthController>();
  late String _tab = _tabs.any((t) => t.$1 == widget.tab) ? widget.tab : 'home';
  late J? _raw = _cache[_cacheKey];
  Object? _error;
  bool _busy = false, _more = false;
  (J?, J?)? _sheet; // (entry, preset)
  J? _detail;
  (J?,)? _ask;
  late String? _openQuestion = widget.question.isEmpty ? null : widget.question;
  PlanStart? _planStart;
  int _tick = 0;
  Timer? _poll;
  final _scroll = ScrollController();
  final _items = GlobalKey<ItemsTabState>();
  final _tabKeys = {for (final t in _tabs) t.$1: GlobalKey()};

  String get _cacheKey => '${_auth.uid}:${widget.id}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _poll = Timer.periodic(const Duration(minutes: 1), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused && (ModalRoute.of(context)?.isCurrent ?? true)) _load();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _showTab());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_busy) return;
    _busy = true;
    try {
      final d = await FundApi.overview(widget.id);
      _cache[_cacheKey] = d;
      if (mounted) {
        setState(() {
          _raw = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _busy = false;
    }
  }

  Future<void> _refresh() async {
    setState(() => _tick++);
    await _load();
  }

  void _showTab() {
    final c = _tabKeys[_tab]?.currentContext;
    if (c != null) Scrollable.ensureVisible(c, alignment: .5, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  void _go(String tab) {
    setState(() => _tab = tab);
    if (_scroll.hasClients) _scroll.jumpTo(0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showTab());
  }

  void _openAsk(J? about) => setState(() {
        _detail = null;
        _ask = (about,);
      });

  Future<void> _openEntry(String eid) async {
    try {
      final e = maps((await FundApi.entries(widget.id, {'id': eid}))['items']).firstOrNull;
      if (e != null && mounted) setState(() => _detail = e);
    } catch (e) {
      notifyError(e);
    }
  }

  void _leave() {
    final nav = Navigator.of(context);
    nav.canPop() ? nav.pop() : nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => const FundListPage()));
  }

  /// অনুষ্ঠান শেষ হলে টিম শুধু দেখবেন (সার্ভারও আটকায়)
  J get _data {
    final raw = _raw!, me = mapOf(raw['me']);
    return truthy(me['locked']) ? {...raw, 'me': {...me, 'member': false, 'manager': false, 'assistant': false}} : raw;
  }

  @override
  Widget build(BuildContext context) {
    if (_raw == null) return _error == null ? _loading() : _failed(_error!);
    final data = _data;
    final user = _auth.user;
    final scope = FundScope(
      id: widget.id,
      data: data,
      reload: _refresh,
      go: _go,
      openEntry: ({preset, entry}) => setState(() => _sheet = (entry, preset)),
      ask: _openAsk,
      myName: user?.name ?? '',
    );
    final event = scope.event, me = scope.me;
    final pending = numOf(data['pending']).toInt(), questions = numOf(data['questions']).toInt();
    final badges = {'review': pending, 'questions': questions};
    final tabs = [
      for (final t in _tabs)
        if (t.$1 != 'review' || scope.manager) t.$1 == 'help' ? (t.$1, portalName(me), t.$3) : t,
    ];
    if (!tabs.any((t) => t.$1 == _tab)) _tab = 'home';
    final canWrite = scope.member && (event['status'] != 'closed' || scope.manager);
    final roleText = scope.member ? (scope.manager ? 'আপনি ম্যানেজার' : 'আপনি সহকারী') : 'শুধু দেখা';
    final title = str(event['title']);
    final home = _tab == 'home';
    final media = MediaQuery.of(context);

    return BackLayer(
      open: !home,
      onBack: () => _go('home'),
      child: Stack(
        children: [
          Column(
            children: [
              TopBar(
                title: home ? title : tabs.firstWhere((t) => t.$1 == _tab).$2,
                subtitle: home ? '$roleText · হালনাগাদ ${dateBn(data['at'], Df.hms)}' : title,
                onBack: _leave,
                onMenu: () => setState(() => _more = true),
                right: [IconBtn(onTap: _refresh, icon: 'undo', iconSize: 19, size: 40, label: 'নতুন করে আনুন')],
              ),
              box(
                hScroll([
                  for (final (key, label, icon) in tabs)
                    Tap(
                      key: _tabKeys[key],
                      onTap: () => _go(key),
                      child: Stack(
                        children: [
                          Padding(
                            padding: pd(12, 10),
                            child: hs([
                              Ic(icon, size: 16, c: _tab == key ? C.brand : C.muted),
                              T(label, s: 13.5, w: 600, c: _tab == key ? C.brand : C.muted),
                              if ((badges[key] ?? 0) > 0) badge(bn(badges[key]), s: 10.5, lh: 16, r: 99, bg: tw('rose', 500), c: Colors.white, p: pd(6)),
                            ], gap: 6, min: true),
                          ),
                          if (_tab == key) Positioned(left: 8, right: 8, bottom: 0, child: box(null, h: 2.5, r: 3, bg: C.solid)),
                        ],
                      ),
                    ),
                ], gap: 4, p: pd(12)),
                w: double.infinity,
                bg: C.surface,
                border: bottomLine(),
              ),
              ex(Padding(
                padding: po(b: media.viewInsets.bottom),
                child: PullRefresh(
                  onRefresh: _refresh,
                  color: C.brand,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: CustomScrollView(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          if (scope.locked) SliverPadding(padding: po(l: 12, r: 12, t: 12), sliver: SliverToBoxAdapter(child: _lockedNote())),
                          SliverPadding(padding: po(l: 12, r: 12, t: home ? 12 : 28, b: 112), sliver: _content(scope, canWrite, tabs)),
                        ],
                      ),
                    ),
                  ),
                ),
              )),
              if (media.viewInsets.bottom == 0)
                BottomTabs([
                  for (final (key, label, icon) in tabs)
                    if (_bottom.contains(key)) NavItem(key, icon, key == 'home' ? 'হোম' : label, () => _go(key), active: _tab == key),
                  NavItem('menu', 'menu', 'মেনু', () => setState(() => _more = true), active: !_bottom.contains(_tab), badge: (scope.manager ? pending : 0) + questions),
                ]),
            ],
          ),
          if (canWrite && _tab == 'items' && maps(data['items']).isNotEmpty && media.viewInsets.bottom == 0)
            Positioned(
              right: 16,
              bottom: 76 + media.padding.bottom,
              child: Tap(
                onTap: () => _items.currentState?.add(),
                child: box(
                  hs([const Ic('plus', size: 22, c: Colors.white), const T('জিনিস যোগ', w: 600, c: Colors.white)], gap: 8, min: true),
                  h: 56,
                  r: 16,
                  bg: C.solid,
                  p: po(l: 16, r: 20),
                  shadow: shadowLg,
                ),
              ),
            ),
          if (canWrite && media.viewInsets.bottom == 0 && !const {'items', 'help', 'plan', 'questions'}.contains(_tab))
            Positioned(
              right: 16,
              bottom: 76 + media.padding.bottom,
              child: Tap(
                onTap: () => scope.openEntry(),
                label: 'নতুন লেনদেন লিখুন',
                child: box(const Center(child: Ic('plus', size: 26, c: Colors.white)), w: 56, h: 56, r: 16, bg: C.solid, shadow: shadowLg),
              ),
            ),
          SideDrawer(
            open: _more,
            onClose: () => setState(() => _more = false),
            heading: title,
            sections: [
              ('এই তহবিল', [for (final (key, label, icon) in tabs) NavItem(key, icon, label, () => _go(key), active: _tab == key, badge: badges[key] ?? 0)]),
              (null, [NavItem('all', 'wallet', 'সব তহবিল', _leave)]),
            ],
          ),
          if (_detail != null)
            EntryDetail(
              key: ValueKey(_detail!['_id']),
              scope: scope,
              entry: _detail!,
              email: user?.email ?? '',
              onClose: () => setState(() => _detail = null),
              onEdit: (e) => setState(() {
                _detail = null;
                _sheet = (e, null);
              }),
            ),
          if (_ask != null)
            AskSheet(
              scope: scope,
              about: _ask!.$1,
              onClose: () => setState(() => _ask = null),
              onSent: (qid) {
                _ask = null;
                _openQuestion = qid;
                _go('questions');
                _load();
              },
            ),
          if (_sheet != null)
            EntrySheet(scope: scope, entry: _sheet!.$1, preset: _sheet!.$2, onClose: () => setState(() => _sheet = null), onSaved: _refresh),
        ],
      ),
    );
  }

  Widget _content(FundScope scope, bool canWrite, List<(String, String, String)> tabs) {
    void open(J e) => setState(() => _detail = e);
    void openPlan(String section, [bool add = false]) {
      _planStart = PlanStart(section, add: add);
      _go('plan');
    }

    Widget one(Widget child) => SliverToBoxAdapter(key: ValueKey(_tab), child: child);
    return switch (_tab) {
      'entries' => EntriesTab(key: const ValueKey('entries'), scope: scope, tick: _tick, onOpen: open),
      'items' => ItemsTab(key: _items, scope: scope, scroll: _scroll),
      'pledges' => PledgesTab(key: const ValueKey('pledges'), scope: scope),
      'plan' => PlanTab(key: const ValueKey('plan'), scope: scope, start: _planStart),
      'cash' => one(CashTab(scope: scope)),
      'report' => one(ReportTab(scope: scope)),
      'review' => ReviewTab(key: const ValueKey('review'), scope: scope, tick: _tick, onOpen: open),
      'questions' => one(QuestionsTab(scope: scope, tick: _tick, openId: _openQuestion, onOpened: () => _openQuestion = null, onOpenEntry: _openEntry, onChanged: _load)),
      'team' => one(TeamPanel(scope: scope)),
      'help' => one(Guide(me: scope.me, event: scope.event)),
      _ => SliverMainAxisGroup(key: const ValueKey('home'), slivers: [
          SliverToBoxAdapter(
            child: vs([
              Glance(scope: scope, canWrite: canWrite, openPlan: openPlan),
              if (truthy(scope.me['admin'])) box(AdminBar(id: widget.id, event: scope.event, onChanged: _refresh, onGone: _leave), bd: C.line, bg: C.surface, r: 12, clip: true),
              gapH(4),
            ], gap: 12),
          ),
          Dashboard(scope: scope, onOpen: open),
        ]),
    };
  }

  Widget _lockedNote() => box(
        hs([
          Padding(padding: po(t: 2), child: Ic('shield', size: 18, c: tw('slate', 500))),
          ex(TR([b('অনুষ্ঠান শেষ।'), sp(' শেষ তারিখ পেরিয়ে যাওয়ায় এখন শুধু দেখা যাবে, কিছু লেখা বা বদলানো যাবে না। ভুল থাকলে সুপার অ্যাডমিনকে জানান।')], s: 14)),
        ], gap: 10, x: top),
        bd: dl(tw('slate', 300), tw('slate', 500, .4)),
        bg: dl(tw('slate', 50), tw('slate', 500, .1)),
        r: 12,
        p: pd(14, 12),
      );

  Widget _loading() => Column(
        children: [
          TopBar(title: 'তহবিল', subtitle: 'খোলা হচ্ছে…', onBack: _leave),
          Padding(padding: pa(12), child: vs([const Skel(h: 224, a: .6), const Skel(h: 192), const Skel(h: 192)], gap: 16)),
        ],
      );

  Widget _failed(Object error) {
    final status = error is DioException ? error.response?.statusCode : null;
    return Column(
      children: [
        TopBar(title: 'তহবিল', onBack: _leave),
        Padding(
          padding: pd(16, 64),
          child: vs([
            iconBox('shield', size: 56, icon_: 26, r: 8, bg: tint('rose'), c: tw('rose', 600)),
            gapH(16),
            T(status == 401 || status == 403 ? 'এই হিসাব দেখার অনুমতি নেই' : status == 404 ? 'ইভেন্টটি পাওয়া যায়নি' : 'হিসাব আনা যায়নি', s: 20, w: 700, align: TextAlign.center),
            gapH(8),
            T(errText(error), c: C.muted, align: TextAlign.center),
            gapH(24),
            wr([Btn('আবার চেষ্টা', onTap: _load), Btn.soft('সব তহবিল', onTap: _leave)], gap: 12),
          ], x: CrossAxisAlignment.center),
        ),
      ],
    );
  }
}
