import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/fund/fund_list.dart';
import 'package:rbc_flutter_professional/features/fund/fund_page.dart';
import 'package:rbc_flutter_professional/features/panjika/panjika_page.dart';
import 'package:rbc_flutter_professional/features/site/site_page.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_list.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_page.dart';

/// নিজের সাইটের ঠিকানার নেটিভ পর্দা। এখনো নেটিভ না হলে null।
Widget? nativeScreen(String pathOrUrl) {
  if (!pathOrUrl.startsWith('/') && !isOwnSite(pathOrUrl)) return null;
  final uri = siteUri(pathOrUrl), parts = [for (final s in uri.pathSegments) if (s.isNotEmpty) s];
  return switch (parts) {
    ['fund'] => const FundListPage(),
    ['fund', final id] => FundPage(id: id, tab: uri.fragment),
    ['suchi'] => const SuchiListPage(),
    ['suchi', final id] => SuchiPage(id: id, part: uri.fragment),
    ['panjika', ...] => PanjikaPage(tab: uri.fragment.replaceFirst('/', '')),
    ['ajker-bangla-tarikh'] => const PanjikaPage(tab: 'panch'),
    _ => null,
  };
}

Widget screenFor(String pathOrUrl) => nativeScreen(pathOrUrl) ?? SitePage(path: pathOrUrl);

Future<void> openLink(BuildContext context, String pathOrUrl) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screenFor(pathOrUrl)));
