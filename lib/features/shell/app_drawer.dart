import 'package:flutter/material.dart';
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
import 'package:rbc_flutter_professional/features/posts/posts_screen.dart';
import 'package:rbc_flutter_professional/features/posts/user_posts_screen.dart';
import 'package:rbc_flutter_professional/features/profile/profile_screen.dart';
import 'package:rbc_flutter_professional/features/services/about_rbc_screen.dart';
import 'package:rbc_flutter_professional/features/services/link_tools_screen.dart';
import 'package:rbc_flutter_professional/features/services/location_share_screen.dart';
import 'package:rbc_flutter_professional/features/services/panchika_screen.dart';
import 'package:rbc_flutter_professional/features/services/services_hub_screen.dart';
import 'package:rbc_flutter_professional/features/services/village_services_screen.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/update/app_update_screen.dart';
import 'package:rbc_flutter_professional/features/update/app_version.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/ui/feedback.dart' show confirmLogout, logoutPink;

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) => MenuFor(builder: _menu);

  Widget _menu(BuildContext context, bool Function(String, List<String>) see) {
    const members = ['admin', 'moderator', 'rbc'];
    final auth = context.watch<AuthController>();
    final user = auth.user;
    String firstLetter = 'R';
    if (user?.name != null && user!.name!.isNotEmpty) {
      firstLetter = user.name![0].toUpperCase();
    }
    return Drawer(
      backgroundColor: RbcColors.surface,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: RbcColors.primary,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  if (user?.photo != null && user!.photo!.isNotEmpty)
                    AppNetworkAvatar(url: user.photo!, size: 76)
                  else
                    Container(
                      height: 76,
                      width: 76,
                      decoration: const BoxDecoration(
                        color: RbcColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          firstLetter,
                          style: const TextStyle(
                            color: RbcColors.primary,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  // AppNetworkAvatar(url: user?.photo ?? '', size: 76),
                  const SizedBox(height: 12),
                  Text(
                    user?.name ?? 'RBC User',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: RbcColors.surface,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(color: RbcColors.surface.withOpacity(.78)),
                  ),
                ],
              ),
            ),
            for (final link in [SiteLinks.panjika, SiteLinks.fund, SiteLinks.suchi, SiteLinks.dashboard, SiteLinks.screenCast])
              if (link.visibleTo(user?.role)) _tile(context, link.icon, link.title, screenFor(link.path)),
            const Divider(color: RbcColors.primary),
            _tile(context, Icons.dashboard_customize_rounded, 'সকল সেবা', const ServicesHubScreen()),
            _tile(context, Icons.info_rounded, 'ক্লাব পরিচিতি', const AboutRbcScreen()),
            _tile(context, Icons.temple_hindu_rounded, 'ক্যালেন্ডার ইভেন্ট', const PanchikaScreen()),
            _tile(context, Icons.volunteer_activism_rounded, 'গ্রাম সেবা', const VillageServicesScreen()),
            _tile(context, Icons.link_rounded, 'প্রয়োজনীয় লিংক', const LinkToolsScreen()),
            const Divider(color: RbcColors.primary),
            _tile(context, Icons.person_rounded, 'প্রোফাইল', const ProfileScreen()),
            _tile(context, Icons.system_update_rounded, 'অ্যাপ আপডেট', const AppUpdateScreen()),
            _tile(context, Icons.my_library_books_rounded, 'আপনার পোস্ট', const UserPostsScreen()),
            _tile(context, Icons.dynamic_feed_rounded, 'সকলের পোস্ট', const PostsScreen()),
            _tile(context, Icons.event_rounded, 'আমাদের উৎসব', const FestivalListScreen()),
            if (see('earns:read', members)) _tile(context, Icons.payments_rounded, 'আয় হিসাব', const EarnListScreen()),
            if (see('spends:read', members)) _tile(context, Icons.receipt_long_rounded, 'ব্যয় হিসাব', const SpendListScreen()),
            if (see('', members)) _tile(context, Icons.account_balance_wallet_rounded, 'মাসিক চাঁদা', const MonthCadaScreen()),
            if (see('pronami:read', const [...members, 'villagers'])) _tile(context, Icons.menu_book_rounded, 'পূজার প্রণামী', const PujaPronamiScreen()),
            const Divider(color: RbcColors.primary),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: logoutPink,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('লগ আউট', style: TextStyle(fontWeight: FontWeight.w800)),
                onPressed: () async {
                  if (!await confirmLogout()) return;
                  if (context.mounted) Navigator.pop(context);
                  await auth.logout();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: AppVersionText(color: RbcColors.primary.withOpacity(.70)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, Widget screen) {
    return ListTile(
      leading: Icon(icon, color: RbcColors.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: RbcColors.primary)),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      },
    );
  }
}
