import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/site/site_page.dart';
import 'package:rbc_flutter_professional/shared/widgets/pro_card.dart';

/// হোমে পঞ্জিকা ও তহবিলের শর্টকাট। তহবিলের অনুমতি না থাকলে তার জায়গায় কর্মসূচি।
class SiteShortcuts extends StatelessWidget {
  const SiteShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthController, String?>((a) => a.user?.role);
    final second = SiteLinks.fund.visibleTo(role) ? SiteLinks.fund : SiteLinks.suchi;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(child: _Shortcut(SiteLinks.panjika)),
          const SizedBox(width: 12),
          Expanded(child: _Shortcut(second)),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.link);

  final SiteLink link;

  @override
  Widget build(BuildContext context) {
    return ProCard(
      padding: const EdgeInsets.all(14),
      onTap: () => SitePage.open(context, link.path),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: RbcColors.accent,
            foregroundColor: RbcColors.primary,
            child: Icon(link.icon),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(link.title, style: const TextStyle(color: RbcColors.primary, fontSize: 16, fontWeight: FontWeight.w900)),
                Text(
                  link.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: RbcColors.primary.withOpacity(.64), fontSize: 11.5, height: 1.25),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
