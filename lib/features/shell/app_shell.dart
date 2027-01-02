import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/services/home_shortcuts.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast_page.dart';
import 'package:rbc_flutter_professional/features/festival/festival_list_screen.dart';
import 'package:rbc_flutter_professional/features/home/home_screen.dart';
import 'package:rbc_flutter_professional/features/posts/add_post_screen.dart';
import 'package:rbc_flutter_professional/features/posts/posts_screen.dart';
import 'package:rbc_flutter_professional/features/profile/profile_screen.dart';
import 'package:rbc_flutter_professional/features/services/services_hub_screen.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/ui/bars.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// নিচের কোন ট্যাব খোলা; মেনুর "অ্যাপের হোম" এটি ০ করে
  static final tab = ValueNotifier<int>(0);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _titles = ['রূপসী বাংলা ক্লাব', 'সেবা', 'পোস্ট', 'ইভেন্ট'];
  static const _tabs = [(Icons.home_rounded, 'হোম'), (Icons.dashboard_customize_rounded, 'সেবা'), (Icons.dynamic_feed_rounded, 'পোস্ট'), (Icons.event_rounded, 'ইভেন্ট')];

  final _screens = const [
    HomeScreen(),
    ServicesHubScreen(),
    PostsScreen(),
    FestivalListScreen(),
  ];

  @override
  void initState() {
    super.initState();
    AppShell.tab.value = 0;
    AppShell.tab.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      HomeShortcuts.show(context.read<AuthController>().user?.role, RbcFirebaseNotificationService.navigatorKey);
    });
  }

  @override
  void dispose() {
    AppShell.tab.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final index = AppShell.tab.value;
    final photo = context.select<AuthController, String>((a) => a.user?.photo ?? '');
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 12,
        title: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/images/fund_icon.png', width: 34, height: 34)),
          const SizedBox(width: 10),
          Expanded(child: Text(_titles[index], maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        actions: [
          ListenableBuilder(
            listenable: ScreenCast.instance,
            builder: (context, _) => IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: SiteLinks.screenCast.title,
              onPressed: () => _open(const ScreenCastPage()),
              icon: Icon(ScreenCast.instance.active ? Icons.cast_connected_rounded : Icons.cast_rounded),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: C.dark ? 'লাইট মোড' : 'ডার্ক মোড',
            onPressed: C.toggle,
            icon: Icon(C.dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          IconButton(
            tooltip: 'প্রোফাইল',
            onPressed: () => _open(const ProfileScreen()),
            icon: photo.isEmpty ? const Icon(Icons.account_circle_rounded, size: 32, color: RbcColors.accent) : AppNetworkAvatar(url: photo, size: 34),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: index == 2
          ? FloatingActionButton.extended(
              backgroundColor: RbcColors.accent,
              foregroundColor: RbcColors.onAccent,
              onPressed: () => _open(const AddPostScreen()),
              icon: const Icon(Icons.add_photo_alternate_rounded),
              label: const Text('পোস্ট'),
            )
          : null,
      body: IndexedStack(index: index, children: _screens),
      bottomNavigationBar: BottomTabs([
        for (final (i, (icon, label)) in _tabs.indexed) NavItem(label, '', label, () => AppShell.tab.value = i, active: i == index, mark: (c, size) => Icon(icon, size: size, color: c)),
        NavItem('menu', '', 'মেনু', () => openAppMenu(context), mark: (c, size) => Icon(Icons.menu_rounded, size: size, color: c)),
      ]),
    );
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}
