import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openOutside(String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
  } on PlatformException {
    // নিচে জানানো হয়
  }
  notifyError('লিংকটি খোলা যায়নি');
}

/// ওয়েবের মতো দেখতে পাতার খাঁচা: রং, লেখার মাপ, ও থিম বদলালে সব নতুন করে আঁকা।
class WebFrame extends StatefulWidget {
  const WebFrame({super.key, required this.child});

  final Widget child;

  @override
  State<WebFrame> createState() => _WebFrameState();
}

class _WebFrameState extends State<WebFrame> {
  @override
  void initState() {
    super.initState();
    C.theme.addListener(_repaint);
    C.load();
  }

  @override
  void dispose() {
    C.theme.removeListener(_repaint);
    super.dispose();
  }

  void _repaint() {
    if (!mounted) return;
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    mark(context as Element);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (C.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: C.surface, systemNavigationBarIconBrightness: C.dark ? Brightness.light : Brightness.dark),
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 1,
          maxScaleFactor: 1.25,
          child: Theme(
            data: ThemeData(
              brightness: C.dark ? Brightness.dark : Brightness.light,
              colorScheme: ColorScheme.fromSeed(seedColor: C.solid, primary: C.brand, brightness: C.dark ? Brightness.dark : Brightness.light),
              textSelectionTheme: TextSelectionThemeData(cursorColor: C.brand, selectionColor: C.brandA(.25), selectionHandleColor: C.brand),
              fontFamily: 'Inter',
              fontFamilyFallback: const ['Kalpurush'],
            ),
            child: DefaultTextStyle(
              style: ts(17),
              child: Builder(
                builder: (context) => Scaffold(
                  backgroundColor: C.surface2,
                  resizeToAvoidBottomInset: false,
                  body: widget.child,
                ),
              ),
            ),
          ),
        ),
      );
}

/// উপরের হেডার: বাঁয়ে ফেরত, মাঝে শিরোনাম, ডানে কাজ ও মেনু।
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.title, this.subtitle, this.onBack, this.onMenu, this.right = const []});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack, onMenu;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => box(
        SizedBox(
          height: 56,
          child: hs([
            if (onBack != null) IconBtn(onTap: onBack, icon: 'arrowLeft', iconSize: 20, size: 40, label: 'ফিরে যান'),
            ex(Padding(
              padding: pd(onBack == null ? 0 : 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(title, s: 16, lh: 20, w: 700, max: 1),
                  if (truthy(subtitle)) T(subtitle!, s: 11.5, lh: 14.4, c: C.muted, max: 1),
                ],
              ),
            )),
            ...right,
            Tap(onTap: C.toggle, label: C.dark ? 'লাইট মোড' : 'ডার্ক মোড', child: SizedBox.square(dimension: 40, child: Center(child: Ic(C.dark ? 'sun' : 'moon', size: 19, c: C.muted)))),
            if (onMenu != null) IconBtn(onTap: onMenu, icon: 'menu', iconSize: 21, size: 40, label: 'মেনু'),
          ], gap: 6),
        ),
        bg: C.surface,
        border: bottomLine(),
        p: po(l: 12, r: 12, t: MediaQuery.paddingOf(context).top),
      );
}

class NavItem {
  const NavItem(this.key, this.icon, this.label, this.onTap, {this.active = false, this.badge = 0, this.bg});

  final String key, icon, label;
  final VoidCallback onTap;
  final bool active;
  final int badge;

  /// দিলে পুরো সারিটি এই রঙের বোতাম, লেখা সাদা।
  final Color? bg;
}

/// ডান দিক থেকে আসা মেনু।
class SideDrawer extends StatefulWidget {
  const SideDrawer({super.key, required this.open, required this.onClose, required this.heading, required this.sections, this.club = true});

  final bool open, club;
  final VoidCallback onClose;
  final String heading;
  final List<(String?, List<NavItem>)> sections;

  @override
  State<SideDrawer> createState() => _SideDrawerState();
}

class _SideDrawerState extends State<SideDrawer> with SingleTickerProviderStateMixin {
  late final _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))..addStatusListener((_) => setState(() {}));

  @override
  void didUpdateWidget(SideDrawer old) {
    super.didUpdateWidget(old);
    if (old.open != widget.open) widget.open ? _in.forward() : _in.reverse();
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Widget _item(NavItem x) => Tap(
        onTap: () {
          widget.onClose();
          x.onTap();
        },
        child: box(
          hs([
            x.icon == 'whatsapp' ? WhatsAppMark(size: 19, c: Color(C.dark ? 0xFF25D366 : 0xFF128C4A)) : Ic(x.icon, size: 19, c: x.bg != null ? Colors.white : x.active ? C.brand : C.muted),
            ex(T(x.label, s: 15, w: x.active || x.bg != null ? 600 : 400, c: x.bg != null ? Colors.white : x.active ? C.brand : C.ink, max: 1)),
            if (x.badge > 0) badge(bn(x.badge), s: 12, lh: 20, w: 400, r: 99, bg: tw('rose', 500), c: Colors.white, p: pd(8)),
          ], gap: 12),
          bg: x.bg ?? (x.active ? C.brandA(.1) : null),
          r: 8,
          p: pd(12, 10),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!widget.open && _in.isDismissed) return const SizedBox.shrink();
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final media = MediaQuery.of(context);
    final nav = Navigator.of(context);
    final name = user == null ? '' : (user.name.isEmpty ? user.email : user.name);
    final tail = [
      NavItem('whatsapp', 'whatsapp', 'হোয়াটসঅ্যাপ গ্রুপে যোগ দিন', () => openOutside(whatsAppGroupUrl)),
      NavItem('home', 'home', 'অ্যাপের হোম', () => nav.popUntil((r) => r.isFirst)),
      NavItem('dashboard', 'grid', 'ড্যাশবোর্ড', () => openLink(context, SiteLinks.dashboard.path)),
      if (user != null)
        NavItem('logout', 'logout', 'লগ আউট', () async {
          if (!await confirmLogout()) return;
          nav.popUntil((r) => r.isFirst);
          await auth.logout();
        }, bg: logoutPink),
    ];
    return Layer(
      onBack: widget.open ? widget.onClose : null,
      child: Stack(
        children: [
          Positioned.fill(child: FadeTransition(opacity: _in, child: GestureDetector(onTap: widget.onClose, child: const ColoredBox(color: Color(0x66000000))))),
          Align(
            alignment: Alignment.centerRight,
            child: SlideTransition(
              position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: _in, curve: Curves.easeOut)),
              child: Container(
                width: (media.size.width * .84).clamp(0, 320),
                height: double.infinity,
                color: C.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    box(
                      vs([
                        hs([
                          const AppMark(size: 44),
                          ex(vs([T(widget.heading, w: 700, max: 1), T('রূপসী বাংলা ক্লাব', s: 12, c: C.muted, max: 1)])),
                        ], gap: 12),
                        if (user != null)
                          box(
                            hs([
                              avatar(name, size: 32, bg: C.solid, c: Colors.white),
                              ex(vs([T(name, s: 14, w: 600, max: 1), T(roleBn[user.role] ?? 'সদস্য', s: 11, c: C.muted, max: 1)])),
                            ], gap: 10),
                            mg: po(t: 16),
                            bg: C.lineA(.35),
                            r: 8,
                            p: pd(12, 8),
                          ),
                      ]),
                      border: bottomLine(),
                      p: po(l: 16, r: 16, b: 16, t: media.padding.top + 16),
                    ),
                    ex(ListView(
                      padding: po(l: 8, r: 8, t: 8, b: 8 + media.padding.bottom),
                      children: [
                        for (final (i, (title, items)) in [...widget.sections, (null, tail)].indexed)
                          box(
                            vs([
                              if (title != null) Padding(padding: po(l: 12, r: 12, t: 6, b: 4), child: T(title, s: 11, w: 600, c: C.muted, track: .3)),
                              ...items.map(_item),
                            ]),
                            mg: po(t: i == 0 ? 0 : 8),
                            p: po(t: i == 0 ? 0 : 8),
                            border: i == 0 ? null : topLine(),
                          ),
                      ],
                    )),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// অ্যাপের চিহ্ন: ক্লাবের লোগো
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/images/fund_icon.png', width: size, height: size, fit: BoxFit.cover));
}

/// নিচের ট্যাব-বার
class BottomTabs extends StatelessWidget {
  const BottomTabs(this.tabs, {super.key});

  final List<NavItem> tabs;

  @override
  Widget build(BuildContext context) => box(
        Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 448),
            child: hs([
              for (final x in tabs)
                ex(Tap(
                  onTap: x.onTap,
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Padding(
                        padding: po(t: 8, b: 6),
                        child: vs([
                          box(Center(child: Ic(x.icon, size: 20, c: x.active ? C.brand : C.muted)), w: 48, h: 28, r: 28, bg: x.active ? C.brandA(.12) : null),
                          T(x.label, s: 10.5, w: 600, c: x.active ? C.brand : C.muted, max: 1),
                        ], gap: 2, x: CrossAxisAlignment.center),
                      ),
                      if (x.badge > 0) Positioned(right: 12, top: 4, child: CountDot(x.badge)),
                    ],
                  ),
                )),
            ]),
          ),
        ),
        bg: C.surface,
        border: topLine(),
        p: po(b: MediaQuery.paddingOf(context).bottom),
      );
}

class CountDot extends StatelessWidget {
  const CountDot(this.count, {super.key, this.ring = false});

  final int count;
  final bool ring;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 18),
        padding: pd(4),
        decoration: BoxDecoration(color: tw('rose', 500), borderRadius: BorderRadius.circular(99), boxShadow: ring ? [BoxShadow(color: C.surface, spreadRadius: 2)] : null),
        child: T(bn(count), s: 10, lh: 18, w: 600, c: Colors.white, align: TextAlign.center),
      );
}

/// হোয়াটসঅ্যাপ গ্রুপে যোগ দেওয়ার কার্ড
class WhatsAppJoin extends StatelessWidget {
  const WhatsAppJoin({super.key});

  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => openOutside(whatsAppGroupUrl),
        child: box(
          Stack(
            children: [
              const Positioned(right: 64, bottom: -32, child: WhatsAppMark(size: 120, c: Color(0x0FFFFFFF))),
              Padding(
                padding: pd(16, 14),
                child: hs([
                  box(const Center(child: WhatsAppMark(size: 28, c: Colors.white)), w: 48, h: 48, r: 16, bg: const Color(0xFF25D366), shadow: shadowSm),
                  ex(vs([
                    const T('আমাদের হোয়াটসঅ্যাপ গ্রুপ', s: 15.5, lh: 21.3, w: 700, c: Colors.white),
                    const T('এক চাপেই যোগ দিন, সব খবর পান', s: 12.5, lh: 17.2, c: Color(0xD9FFFFFF)),
                  ])),
                  box(const T('যোগ দিন', s: 13.5, w: 700, c: Color(0xFF075E54)), bg: Colors.white, r: 99, p: pd(16, 8)),
                ], gap: 12),
              ),
            ],
          ),
          r: 16,
          clip: true,
          grad: const LinearGradient(colors: [Color(0xFF075E54), Color(0xFF0F7A6D)]),
          shadow: shadowSm,
        ),
      );
}

/// তিন ভাগের অঙ্কের সারি
Widget statRow(List<(String, String, Color)> cells) => dividedX([
      for (final (l, v, dot) in cells)
        Padding(
          padding: pd(12, 10),
          child: vs([
            hs([box(null, w: 6, h: 6, r: 6, bg: dot), ex(T(l, s: 11, c: C.muted, max: 1))], gap: 6),
            T(v, s: 15, w: 700, max: 1),
          ]),
        ),
    ]);
