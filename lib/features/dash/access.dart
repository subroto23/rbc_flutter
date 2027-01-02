import 'package:rbc_flutter_professional/features/fund/common.dart';

/*
 * ড্যাশবোর্ডের বিভাগ ও কে কোনটি দেখতে পারে (ওয়েবের navigation.js, hubs.js ও access.js-এর সমান)।
 * এখানে শুধু দেখানো-লুকানো হয়; প্রতিটি কাজের আসল অনুমতি সার্ভার নিজে যাচাই করে।
 */

const _admin = ['admin'];
const _managers = ['admin', 'moderator'];
const _rbcAdmin = ['admin', 'rbc'];
const _contributors = ['admin', 'moderator', 'rbc', 'villagers'];

const roleLabels = {'admin': 'অ্যাডমিন', 'moderator': 'মডারেটর', 'rbc': 'ক্লাব সদস্য', 'villagers': 'গ্রামবাসী', 'user': 'সাধারণ সদস্য'};

/// লগইন করা মানুষটির রোল ও বাড়তি অনুমতি
class Me {
  Me(this.data);

  final J data;

  String get id => idOf(data);
  String get name => str(data['name']);
  String get email => str(data['email']);
  String get role => truthy(data['role']) ? str(data['role']) : 'user';
  List<String> get perms => [for (final p in data['effectivePermissions'] is List ? data['effectivePermissions'] as List : const []) '$p'];
  List<String> get customRoles => [for (final r in maps(data['customRoleNames'])) str(r['name'])];
  bool get admin => role == 'admin';

  /// "earns:delete" ধরনের কাজ করা যাবে কি না
  bool can(String perm, [List<String> roles = _admin]) => roles.contains(role) || perms.contains(perm);
}

/// সংরক্ষিত ডকুমেন্টের ধরন ও কোনটি দেখতে কোন অনুমতি লাগে (সার্ভারও একই নিয়ম মানে)
const docRead = {'notice': 'documents:read', 'payslip': 'receipts:read', 'report': 'reports:read'};

class DashTab {
  const DashTab(this.key, this.label, this.icon, this.roles, {this.perm, this.perms = const [], this.short, this.form = false});

  final String key, label, icon;

  /// নিচের বারের ছোট নাম
  final String? short;

  /// নতুন কিছু যোগ করার ফর্ম: নিচের বারে নয়, "যোগ করুন" বোতামে থাকে
  final bool form;
  final List<String> roles;
  final String? perm;

  /// এর যেকোনো একটি থাকলেও খোলে
  final List<String> perms;

  bool open(Me me) => roles.contains(me.role) || perm != null && me.perms.contains(perm) || perms.any(me.perms.contains);
}

class Hub {
  const Hub(this.href, this.label, this.icon, {this.title, this.hint = '', this.roles, this.perm, this.tabs = const [], this.also = const []});

  final String href, label, icon, hint;

  /// ভেতরের পাতার নাম (না দিলে label)
  final String? title, perm;
  final List<String>? roles;
  final List<DashTab> tabs;

  /// পুরোনো ঠিকানা → ট্যাব
  final List<(String, String)> also;

  List<DashTab> tabsFor(Me me) => [for (final t in tabs) if (t.open(me)) t];
  bool open(Me me) => roles == null || roles!.contains(me.role) || perm != null && me.perms.contains(perm) || tabs.any((t) => t.open(me));
}

const pdfHref = 'pdf';

const hubs = <Hub>[
  Hub('/dashboard/profile', 'প্রোফাইল', 'user'),
  Hub('/dashboard/finance', 'আয়-ব্যয়', 'coins', hint: 'আয়, ব্যয় ও পূজার হিসাব', roles: _rbcAdmin, tabs: [
    DashTab('earns', 'আয়ের তালিকা', 'up', _rbcAdmin, perm: 'earns:read', short: 'আয়'),
    DashTab('spends', 'ব্যয়ের তালিকা', 'down', _rbcAdmin, perm: 'spends:read', short: 'ব্যয়'),
    DashTab('add-earn', 'আয় যোগ', 'plus', _admin, perm: 'earns:create', form: true),
    DashTab('add-spend', 'ব্যয় যোগ', 'plus', _admin, perm: 'spends:create', form: true),
    DashTab('puja', 'পূজার হিসাব যোগ', 'lamp', _admin, perm: 'puja:create', form: true),
  ], also: [('create-earn', 'add-earn'), ('create-spend', 'add-spend'), ('pujaparbon', 'puja')]),
  Hub('/dashboard/dues-center', 'বকেয়া ও চাঁদা', 'wallet', hint: 'মাসিক চাঁদা, বকেয়া ও লেনদেন', roles: _rbcAdmin, tabs: [
    DashTab('overview', 'বকেয়ার তালিকা', 'list', _admin, perm: 'monthly:read', short: 'বকেয়া'),
    DashTab('my', 'আমার মাসিক চাঁদা', 'user', ['rbc'], short: 'আমার চাঁদা'),
    DashTab('ledger', 'বকেয়া ও লেনদেন', 'ledger', _admin, perm: 'dues:read', short: 'লেনদেন'),
    DashTab('new', 'নতুন বকেয়া', 'plus', _admin, perm: 'dues:create', form: true),
    DashTab('monthly', 'মাসিক চাঁদা জমা', 'calendar', _admin, perm: 'monthly:create', form: true),
  ], also: [('usercada', 'my'), ('admin-month-cada-show', 'overview'), ('dues-update', 'ledger'), ('dues', 'new'), ('monthcada', 'monthly')]),
  Hub('/fund', 'ইভেন্ট তহবিল (লাইভ)', 'ledger', hint: 'পূজা বা অনুষ্ঠানের আয়-ব্যয়, ফর্দ, চাঁদা ও অনুমোদন', roles: _contributors),
  Hub('/dashboard/pronami', 'পূজার প্রণামী', 'lamp', hint: 'প্রণামীর তালিকা ও জমা', roles: _managers, tabs: [
    DashTab('list', 'প্রণামী ও জমা', 'coins', _managers, perm: 'pronami:read'),
  ], also: [('addcada', 'list'), ('useralllcada', 'list')]),
  Hub('/present', 'প্রেজেন্টেশন (টিভি)', 'video', hint: 'সভায় টিভি বা প্রজেক্টরে হিসাব দেখান', roles: _admin, perm: 'present:read'),
  Hub(pdfHref, 'হিসাব ডাউনলোড (PDF)', 'download', roles: _admin, perm: 'pdf:read'),
  Hub('/dashboard/content', 'সংবাদ ও উৎসব', 'pen', hint: 'পোস্ট, উৎসব ও টাইটেল', roles: _contributors, tabs: [
    DashTab('posts', 'পোস্টসমূহ', 'list', _contributors, short: 'পোস্ট'),
    DashTab('new-post', 'নতুন পোস্ট', 'pen', _contributors, form: true),
    DashTab('events', 'উৎসব সমূহ', 'calendar', _contributors, short: 'উৎসব'),
    DashTab('new-event', 'নতুন উৎসব', 'plus', _contributors, form: true),
    DashTab('titles', 'টাইটেল', 'list', _admin, perm: 'titles:read'),
    DashTab('new-title', 'নতুন টাইটেল', 'plus', _admin, perm: 'titles:create', form: true),
  ], also: [('postcreate', 'new-post'), ('usersposts', 'posts'), ('addevent', 'new-event'), ('userevents', 'events'), ('addmarquee', 'new-title'), ('titleupdate', 'titles')]),
  Hub('/dashboard/members', 'সদস্য ও যোগাযোগ', 'users', hint: 'ইউজার, রোল ও অনুমতি, গ্রামবাসী, ই-মেইল', roles: _admin, tabs: [
    DashTab('users', 'ব্যবহারকারী', 'shield', _admin, short: 'ইউজার'),
    DashTab('roles', 'রোল ও অনুমতি', 'shield', _admin, short: 'রোল'),
    DashTab('villagers', 'গ্রামবাসী', 'users', _admin, perm: 'villagers:read'),
    DashTab('messages', 'ই-মেইল ও নোটিফিকেশন', 'mail', _admin, perm: 'messages:create', short: 'বার্তা'),
  ], also: [('manageusers', 'users'), ('village-people', 'villagers'), ('send-email', 'messages')]),
  Hub('/dashboard/tools', 'অন্যান্য টুলস', 'pen', hint: 'নোটিশ, টাকার রশিদ, সংরক্ষিত ডকুমেন্ট', roles: _admin, tabs: [
    DashTab('notice', 'নোটিশ ও প্যাড', 'pen', _admin, perm: 'documents:create', short: 'নোটিশ'),
    DashTab('payslip', 'টাকার রশিদ', 'wallet', _admin, perm: 'receipts:create', short: 'রশিদ'),
    DashTab('history', 'সংরক্ষিত ডকুমেন্ট', 'history', _admin, perms: ['documents:read', 'receipts:read', 'reports:read'], short: 'ডকুমেন্ট'),
    DashTab('links', 'পুরনো টুলস', 'link', _admin, perm: 'links:read', short: 'পুরনো'),
  ], also: [('others-url', 'links')]),
  Hub('/dashboard/activity', 'কার্যক্রমের ইতিহাস', 'history', hint: 'কে কখন কী করেছে, কতজন অ্যাপ চালাচ্ছেন', roles: _admin, tabs: [
    DashTab('all', 'সব কার্যক্রম', 'history', _admin, short: 'সব'),
    DashTab('finance', 'আর্থিক পরিবর্তন', 'coins', _admin, short: 'আর্থিক'),
    DashTab('trash', 'মুছে ফেলা তথ্য', 'trash', _admin, short: 'মুছে ফেলা'),
    DashTab('app', 'অ্যাপ ব্যবহারকারী', 'users', _admin, short: 'অ্যাপ'),
  ]),
  Hub('/dashboard/settings', 'সাইট সেটিংস', 'image', hint: 'ব্যানার ও গুগল মিট', roles: _admin, tabs: [
    DashTab('banners', 'ব্যানার', 'image', _admin, perm: 'banners:create'),
    DashTab('meet', 'গুগল মিট', 'video', _admin, perm: 'meet:update'),
    DashTab('present', 'প্রেজেন্টেশন', 'video', _admin, short: 'টিভি'),
    DashTab('server', 'সার্ভারের ঠিকানা', 'link', _admin, short: 'সার্ভার'),
  ], also: [('add-banner', 'banners'), ('google-meet', 'meet')]),
];

/// `/dashboard/seg` কোন বিভাগের কোন ট্যাব (পুরোনো ঠিকানাও চলে)
(Hub, String)? findHub(String seg) {
  for (final h in hubs) {
    if (h.href == '/dashboard/$seg') return (h, '');
    for (final (old, tab) in h.also) {
      if (old == seg) return (h, tab);
    }
  }
  return null;
}
