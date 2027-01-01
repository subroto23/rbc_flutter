import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';

/// ওয়েবসাইটের একটি পাতা, অ্যাপের ভেতরে খোলে।
class SiteLink {
  const SiteLink(this.path, this.title, this.subtitle, this.icon, {this.roles});

  final String path;
  final String title;
  final String subtitle;
  final IconData icon;

  /// null হলে সবার জন্য; নইলে শুধু এই রোলগুলো দেখবে (ওয়েবের মেনুর নিয়মেই, সার্ভারও আলাদা যাচাই করে)।
  final List<String>? roles;

  bool visibleTo(String? role) => roles == null || roles!.contains(role);
}

class SiteLinks {
  SiteLinks._();

  /// ওয়েবের FUND_ROLES: সাধারণ সদস্য (user) তহবিল দেখেন না।
  static const fundRoles = ['admin', 'moderator', 'rbc', 'villagers'];

  static const panjika = SiteLink('/panjika', 'পঞ্জিকা', 'তিথি, পূজা-পার্বণ, বিবাহের দিন', Icons.calendar_month_rounded);
  static const fund = SiteLink('/fund', 'তহবিল', 'পূজা ও অনুষ্ঠানের আয়-ব্যয়', Icons.account_balance_wallet_rounded, roles: fundRoles);
  static const suchi = SiteLink('/suchi', 'কর্মসূচি', 'পূজার কর্মসূচি ও কমিটি', Icons.event_note_rounded);
  /// ফোনের পুরো পর্দা টিভিতে; শুধু অ্যাপে আছে, ওয়েবে নেই
  static const screenCast = SiteLink('/cast/screen', 'অ্যাপ টিভিতে দেখান', 'ফোনের পর্দাই টিভিতে দেখা যাবে', Icons.cast_rounded);
  static const dashboard = SiteLink('/dashboard', 'ড্যাশবোর্ড', 'আপনার সব কাজ এক জায়গায়', Icons.grid_view_rounded);

  /// ওয়েবের যে ফিচারগুলো অ্যাপে আগে ছিল না। আগের ফিচারগুলো (আয়, ব্যয়, চাঁদা, প্রণামী, উৎসব) অ্যাপের
  /// নিজের পর্দাতেই আগের ডিজাইনে থাকে, তাই এখানে নেই।
  static const all = <SiteLink>[
    panjika,
    fund,
    suchi,
    SiteLink('/upcomming', 'উৎসবের তালিকা', 'সামনের পূজা-পার্বণ ও অনুষ্ঠান', Icons.celebration_rounded),
    SiteLink('/pujacalculation', 'পূজার হিসাব', 'আগের পূজাগুলোর আয়-ব্যয়', Icons.temple_hindu_rounded, roles: fundRoles),
    SiteLink('/posts/all', 'সংবাদ', 'ক্লাবের সর্বশেষ খবর', Icons.newspaper_rounded),
    SiteLink('/videos', 'ভিডিও', 'ক্লাবের ভিডিও', Icons.play_circle_rounded),
    SiteLink('/weather', 'আবহাওয়া', 'আজকের ও আগামী দিনের', Icons.wb_sunny_rounded),
    screenCast,
    SiteLink('/cast', 'টিভির রিমোট', 'টিভিতে বাছাই করা পাতা', Icons.settings_remote_rounded),
    dashboard,
  ];

  static List<SiteLink> visible(String? role) => all.where((l) => l.visibleTo(role)).toList();
}

/// নিজের ওয়েবসাইট কি না। লগইনের তথ্য শুধু এই ঠিকানাগুলোর পাতাই পায়।
bool isOwnSite(String? url) {
  final uri = Uri.tryParse(url ?? '');
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty || uri.port != 443) return false;
  return AppConfig.siteHosts.contains(uri.host.toLowerCase());
}

/// '/fund' বা নিজের সাইটের পুরো ঠিকানা থেকে মূল ডোমেইনের ঠিকানা।
Uri siteUri(String pathOrUrl) {
  final base = Uri.parse(AppConfig.websiteUrl);
  if (pathOrUrl.startsWith('/') && !pathOrUrl.startsWith('//')) return base.resolve(pathOrUrl);
  final uri = Uri.parse(pathOrUrl);
  return isOwnSite(pathOrUrl) ? uri.replace(host: base.host) : uri;
}
