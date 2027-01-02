import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/calculation/earn_list_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/month_cada_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/puja_pronami_screen.dart';
import 'package:rbc_flutter_professional/features/calculation/spend_list_screen.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart' show MenuFor;
import 'package:rbc_flutter_professional/features/festival/festival_list_screen.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/posts/posts_screen.dart';
import 'package:rbc_flutter_professional/features/posts/user_posts_screen.dart';
import 'package:rbc_flutter_professional/features/profile/profile_screen.dart';
import 'package:rbc_flutter_professional/features/services/about_rbc_screen.dart';
import 'package:rbc_flutter_professional/features/services/link_tools_screen.dart';
import 'package:rbc_flutter_professional/features/services/location_share_screen.dart';
import 'package:rbc_flutter_professional/features/services/panchika_screen.dart';
import 'package:rbc_flutter_professional/features/services/services_hub_screen.dart';
import 'package:rbc_flutter_professional/features/services/village_services_screen.dart';
import 'package:rbc_flutter_professional/features/shell/app_shell.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/update/app_update_screen.dart';
import 'package:rbc_flutter_professional/features/update/app_version.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';

/*
 * পুরো অ্যাপের একটাই মেনু। যে পাতা থেকেই খোলা হোক, ডান দিক থেকে একই মেনু আসে;
 * পাতার নিজের কিছু থাকলে ([here]) তা সবার উপরে থাকে।
 */

/// মেনুর এক ভাগ: শিরোনাম ও সারিগুলো
typedef MenuPart = (String?, List<NavItem>);

/// [logout] false হলে লগআউটের বোতাম থাকে না (তহবিল)।
Future<void> openAppMenu(BuildContext context, {List<MenuPart> here = const [], bool logout = true}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'মেনু বন্ধ করুন',
    barrierColor: const Color(0x80000000),
    transitionDuration: const Duration(milliseconds: 230),
    pageBuilder: (_, __, ___) => AppMenu(here: here, logout: logout),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
      child: child,
    ),
  );
}

/// আগের ধাঁচের পাতাগুলোর উপরের বারের মেনু বোতাম
class MenuButton extends StatelessWidget {
  const MenuButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(tooltip: 'মেনু', onPressed: () => openAppMenu(context), icon: const Icon(Icons.menu_rounded));
}

class AppMenu extends StatelessWidget {
  const AppMenu({super.key, this.here = const [], this.logout = true});

  final List<MenuPart> here;
  final bool logout;

  static const _members = ['admin', 'moderator', 'rbc'];

  void _run(BuildContext context, void Function(NavigatorState nav) then) {
    final nav = Navigator.of(context)..pop();
    then(nav);
  }

  void _open(BuildContext context, Widget Function() screen) => _run(context, (nav) => nav.push(MaterialPageRoute<void>(builder: (_) => screen())));

  void _home(BuildContext context) => _run(context, (nav) {
        AppShell.tab.value = 0;
        nav.popUntil((r) => r.isFirst);
      });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), pad = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        // ডান দিকে টানলে বন্ধ হয়
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) > 250) Navigator.of(context).maybePop();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: C.surface2, systemNavigationBarIconBrightness: C.dark ? Brightness.light : Brightness.dark),
          child: MediaQuery.withClampedTextScaling(
            minScaleFactor: 1,
            maxScaleFactor: 1.2,
            child: Material(
              color: C.surface2,
              clipBehavior: Clip.antiAlias,
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(24)),
              child: SizedBox(
                width: (size.width * .86).clamp(0, 340),
                height: double.infinity,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _head(context, pad.top),
                  ex(MenuFor(builder: (context, see) => _list(context, see, pad.bottom))),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _head(BuildContext context, double safe) {
    final user = context.watch<AuthController>().user;
    final name = user == null ? 'রূপসী বাংলা ক্লাব' : (user.name.isEmpty ? user.email : user.name);
    return box(
      vs([
        hs([
          ex(Tap(
            onTap: user == null ? null : () => _open(context, () => const ProfileScreen()),
            label: 'প্রোফাইল',
            child: hs([
              if (user == null)
                const AppMark(size: 48)
              else if ((user.photo ?? '').isNotEmpty)
                AppNetworkAvatar(url: user.photo!, size: 48)
              else
                avatar(name, size: 48, s: 19, bg: const Color(0x2EFFFFFF), c: Colors.white),
              ex(vs([
                T(name, s: 16.5, lh: 23, w: 700, c: Colors.white, max: 1),
                T(user == null ? 'কাদিরদী, বোয়ালমারী, ফরিদপুর' : roleBn[user.role] ?? 'সদস্য', s: 12.5, lh: 18, c: const Color(0xC7FFFFFF), max: 1),
              ])),
            ], gap: 12),
          )),
          Tap(
            onTap: () => Navigator.of(context).pop(),
            label: 'মেনু বন্ধ করুন',
            child: const SizedBox.square(dimension: 40, child: Icon(Icons.close_rounded, size: 22, color: Colors.white)),
          ),
        ], gap: 6),
        gapH(14),
        const ThemeSwitch(),
      ]),
      bg: RbcColors.deep,
      border: Border(bottom: BorderSide(color: dl(RbcColors.accent, C.line), width: C.dark ? 1 : 2)),
      p: po(l: 16, r: 8, t: safe + 14, b: 16),
    );
  }

  Widget _list(BuildContext context, bool Function(String, List<String>) see, double safe) {
    final auth = context.watch<AuthController>();
    final role = auth.user?.role;
    final app = [
      for (final l in [SiteLinks.panjika, SiteLinks.fund, SiteLinks.suchi, SiteLinks.dashboard])
        if (l.visibleTo(role)) _Row(l.icon, l.title, () => _open(context, () => screenFor(l.path))),
    ];
    final money = [
      if (see('earns:read', _members)) _Row(Icons.payments_rounded, 'আয় হিসাব', () => _open(context, () => const EarnListScreen())),
      if (see('spends:read', _members)) _Row(Icons.receipt_long_rounded, 'ব্যয় হিসাব', () => _open(context, () => const SpendListScreen())),
      if (see('', _members)) _Row(Icons.savings_rounded, 'মাসিক চাঁদা', () => _open(context, () => const MonthCadaScreen())),
      if (see('pronami:read', const [..._members, 'villagers'])) _Row(Icons.menu_book_rounded, 'পূজার প্রণামী', () => _open(context, () => const PujaPronamiScreen())),
    ];
    return ListView(
      padding: po(l: 12, r: 12, t: 12, b: 16 + safe),
      children: [
        _homeTile(context),
        for (final (title, items) in here)
          if (items.isNotEmpty) _part(title, [for (final x in items) _Row.of(x, () => _run(context, (_) => x.onTap()))]),
        _part(here.isEmpty ? null : 'অ্যাপের সব', app),
        if (money.isNotEmpty) _part('হিসাব', money),
        _part('উৎসব ও পোস্ট', [
          _Row(Icons.celebration_rounded, 'আমাদের উৎসব', () => _open(context, () => const FestivalListScreen())),
          _Row(Icons.edit_calendar_rounded, 'ক্যালেন্ডার ইভেন্ট', () => _open(context, () => const PanchikaScreen())),
          _Row(Icons.dynamic_feed_rounded, 'সকলের পোস্ট', () => _open(context, () => const PostsScreen())),
          _Row(Icons.history_edu_rounded, 'আপনার পোস্ট', () => _open(context, () => const UserPostsScreen())),
        ]),
        _part('ক্লাব ও গ্রাম', [
          _Row(Icons.dashboard_customize_rounded, 'সকল সেবা', () => _open(context, () => const ServicesHubScreen())),
          _Row(Icons.volunteer_activism_rounded, 'গ্রাম সেবা', () => _open(context, () => const VillageServicesScreen())),
          _Row(Icons.info_rounded, 'ক্লাব পরিচিতি', () => _open(context, () => const AboutRbcScreen())),
          _Row(Icons.link_rounded, 'প্রয়োজনীয় লিংক', () => _open(context, () => const LinkToolsScreen())),
          _Row(Icons.share_location_rounded, 'লাইভ লোকেশন', () => _open(context, () => const LocationShareScreen())),
          _Row(null, 'হোয়াটসঅ্যাপ গ্রুপে যোগ দিন', () => _run(context, (_) => openOutside(whatsAppGroupUrl))),
        ]),
        _part('অ্যাপ', [
          _Row(Icons.person_rounded, 'প্রোফাইল', () => _open(context, () => const ProfileScreen())),
          _Row(SiteLinks.screenCast.icon, SiteLinks.screenCast.title, () => _open(context, () => screenFor(SiteLinks.screenCast.path))),
          _Row(Icons.system_update_rounded, 'অ্যাপ আপডেট', () => _open(context, () => const AppUpdateScreen())),
        ]),
        if (logout && auth.user != null)
          Padding(
            padding: po(t: 16),
            child: Tap(
              onTap: () async {
                if (!await confirmLogout()) return;
                if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                await auth.logout();
              },
              child: box(
                hs([const Icon(Icons.logout_rounded, size: 20, color: Colors.white), const T('লগ আউট', s: 15.5, w: 700, c: Colors.white)], gap: 10, m: MainAxisAlignment.center),
                bg: logoutPink,
                r: 16,
                p: pd(16, 13),
              ),
            ),
          ),
        Padding(padding: po(t: 10), child: AppVersionText(color: C.muted)),
      ],
    );
  }

  Widget _homeTile(BuildContext context) => Tap(
        onTap: () => _home(context),
        child: box(
          hs([
            const Icon(Icons.home_rounded, size: 22, color: RbcColors.onAccent),
            const Expanded(child: T('অ্যাপের হোম', s: 15.5, w: 700, c: RbcColors.onAccent, max: 1)),
            const Icon(Icons.arrow_forward_rounded, size: 18, color: RbcColors.onAccent),
          ], gap: 12),
          bg: RbcColors.accent,
          r: 16,
          p: pd(14, 13),
        ),
      );

  Widget _part(String? title, List<_Row> rows) => Padding(
        padding: po(t: title == null ? 12 : 16),
        child: vs([
          if (title != null) Padding(padding: po(l: 6, b: 7), child: T(title, s: 12.5, lh: 18, w: 700, c: C.muted, max: 1)),
          box(vs(rows), bg: C.surface, bd: C.line, r: 18, clip: true, p: pd(0, 4)),
        ]),
      );
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.onTap)
      : item = null,
        active = false,
        badge_ = 0;

  _Row.of(NavItem x, this.onTap)
      : icon = null,
        item = x,
        label = x.label,
        active = x.active,
        badge_ = x.badge;

  /// দুটোই null হলে হোয়াটসঅ্যাপের চিহ্ন
  final IconData? icon;
  final NavItem? item;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final int badge_;

  @override
  Widget build(BuildContext context) {
    final look = active ? C.brand : C.ink;
    return Tap(
      onTap: onTap,
      child: box(
        hs([
          SizedBox(
            width: 24,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: 21, color: C.brand)
                  : item != null
                      ? item!.look(C.brand, 20)
                      : WhatsAppMark(size: 20, c: dl(const Color(0xFF128C4A), const Color(0xFF25D366))),
            ),
          ),
          ex(T(label, s: 15, lh: 22, w: active ? 700 : 500, c: look, max: 1)),
          if (badge_ > 0) badge(bn(badge_), s: 12, lh: 20, w: 400, r: 99, bg: tw('rose', 500), c: Colors.white, p: pd(8)),
        ], gap: 12),
        bg: active ? C.brandA(.1) : null,
        p: pd(14, 10.5),
      ),
    );
  }
}

/// লাইট ও ডার্কের একটাই সুইচ: যা বাছাই হয়, পুরো অ্যাপে তা-ই।
class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});

  Widget _side(bool night, IconData icon, String label) {
    final on = C.dark == night;
    return ex(Semantics(
      selected: on,
      child: Tap(
        onTap: () => C.pick(night),
        label: label,
        child: ExcludeSemantics(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: pd(8, 8),
            decoration: BoxDecoration(color: on ? RbcColors.accent : const Color(0x00F4B400), borderRadius: BorderRadius.circular(11)),
            child: hs([
              Icon(icon, size: 18, color: on ? RbcColors.onAccent : const Color(0xCCFFFFFF)),
              T(label, s: 14, lh: 20, w: 700, c: on ? RbcColors.onAccent : const Color(0xCCFFFFFF), max: 1),
            ], gap: 7, m: MainAxisAlignment.center),
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => box(
        hs([_side(false, Icons.light_mode_rounded, 'লাইট'), _side(true, Icons.dark_mode_rounded, 'ডার্ক')], gap: 4),
        bg: const Color(0x1FFFFFFF),
        r: 14,
        mg: po(r: 8),
        p: pa(3),
      );
}
