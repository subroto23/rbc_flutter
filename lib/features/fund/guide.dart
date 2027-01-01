import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/ui/video.dart';

String _mine(J me) => truthy(me['admin']) ? 'admin' : truthy(me['manager']) ? 'manager' : truthy(me['assistant']) ? 'assistant' : 'viewer';
const _portal = {'admin': 'সুপার অ্যাডমিন পোর্টাল', 'manager': 'ম্যানেজার পোর্টাল', 'assistant': 'সহকারী পোর্টাল', 'viewer': 'নির্দেশিকা'};
String portalName(J me) => _portal[_mine(me)]!;

/// কে কী করবেন, কীভাবে করবেন: নিজের ভূমিকার অংশ।
class Guide extends StatelessWidget {
  const Guide({super.key, required this.me, required this.event});

  final J me, event;

  static VideoCard _video(Map<String, Object> v, String heading, [String chapter = '']) {
    final chapters = [for (final c in v['chapters']! as List) ((c as List)[0] as int, '${c[1]}')];
    return VideoCard(
      heading: heading,
      src: AppConfig.media('${v['src']}'),
      poster: AppConfig.media('${v['poster']}'),
      seconds: v['seconds']! as int,
      chapters: chapters,
      startAt: chapters.where((c) => c.$2 == chapter).firstOrNull?.$1 ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mine = _mine(me), r = guideRoles[mine]!, admin = mine == 'admin';
    final campaign = mapOf(event['campaign']);
    return vs([
      if (admin) _video(fundAdminGuide, 'সুপার অ্যাডমিনের ভিডিও'),
      if (mine != 'viewer') _video(fundGuide, admin ? 'ম্যানেজার ও সহকারীর ভিডিও' : 'ভিডিওতে পুরো নিয়ম', mine == 'assistant' ? 'সহকারীর কাজ' : admin ? 'ম্যানেজারের কাজ' : 'শুরু'),
      CardBox(
        title: mine == 'viewer' ? '${r['title']}' : '${_portal[mine]}: আপনার কাজ',
        child: vs([
          T('${r['who']}', s: 14, c: C.muted),
          for (final (i, s) in (r['steps']! as List).indexed)
            hs([
              box(Center(child: T(bn(i + 1), s: 12, w: 600, c: C.brand)), w: 24, h: 24, r: 99, bg: C.brandA(.1)),
              ex(TR([b('${(s as List)[0]}।'), sp(' ${s[1]}')], s: 14, lh: 22.75)),
            ], gap: 12, x: top),
        ], gap: 12),
      ),
      CardBox(
        title: 'শব্দগুলোর মানে',
        child: vs([for (final t in guideTerms) vs([T(t[0], s: 14, w: 600), T(t[1], s: 14, c: C.muted)])], gap: 10),
      ),
      CardBox(
        title: 'নিয়ম',
        child: vs([
          for (final t in [
            'লেনদেন মুছতে পারেন শুধু সুপার অ্যাডমিন। ভুল হলে বদলান বা বাতিল করুন।',
            'প্রতিটি বদলে কে, কখন, আগে কী ছিল এবং কী হলো, সব সংরক্ষিত থাকে।',
            if (campaign.isNotEmpty) 'প্রণামী (${campaign['title']}) “চাঁদা” ট্যাব বা প্রণামীর পাতা, যেকোনো এক জায়গায় লিখলেই দুই জায়গায় দেখা যায়।',
            'সব তথ্যের একটি কপি প্রতিদিন আলাদা করে রাখা হয়, তাই হিসাব হারায় না।',
          ])
            hs([Padding(padding: po(t: 9, l: 6), child: box(null, w: 5, h: 5, r: 5, bg: C.ink)), ex(T(t, s: 14, lh: 22.75))], gap: 10, x: top),
        ], gap: 6),
      ),
    ], gap: 16);
  }
}
