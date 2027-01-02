import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/cast/cast_page.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast_page.dart';
import 'package:rbc_flutter_professional/features/dash/dash_page.dart';
import 'package:rbc_flutter_professional/features/fund/fund_list.dart';
import 'package:rbc_flutter_professional/features/fund/fund_page.dart';
import 'package:rbc_flutter_professional/features/news/news_list.dart';
import 'package:rbc_flutter_professional/features/news/news_page.dart';
import 'package:rbc_flutter_professional/features/panjika/panjika_page.dart';
import 'package:rbc_flutter_professional/features/posts/post_page.dart';
import 'package:rbc_flutter_professional/features/site/more_screens.dart';
import 'package:rbc_flutter_professional/features/site/site_page.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_list.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_page.dart';
import 'package:rbc_flutter_professional/features/videos/video_data.dart';
import 'package:rbc_flutter_professional/features/videos/videos_page.dart';
import 'package:rbc_flutter_professional/features/weather/weather_page.dart';

/// নিজের সাইটের ঠিকানার নেটিভ পর্দা। এখনো নেটিভ না হলে null।
Widget? nativeScreen(String pathOrUrl) {
  if (!pathOrUrl.startsWith('/') && !isOwnSite(pathOrUrl)) return null;
  final uri = siteUri(pathOrUrl), parts = [for (final s in uri.pathSegments) if (s.isNotEmpty) s];
  return switch (parts) {
    ['fund'] => const FundListPage(),
    ['fund', final id] => FundPage(id: id, tab: uri.fragment, question: uri.queryParameters['question'] ?? ''),
    ['suchi'] => const SuchiListPage(),
    ['suchi', final id] => SuchiPage(id: id, part: uri.fragment),
    ['panjika', ...] => PanjikaPage(tab: uri.fragment.replaceFirst('/', '')),
    ['ajker-bangla-tarikh'] => const PanjikaPage(tab: 'panch'),
    ['posts', 'all', 'page', final n] => NewsListScreen(page: int.tryParse(n) ?? 1),
    ['posts', 'all'] => NewsListScreen(q: uri.queryParameters['q'] ?? ''),
    ['post', 'view', final id] => NewsScreen(id: id),
    ['post', final id] when RegExp(r'^[0-9a-f]{24}$').hasMatch(id) => PostScreen(id, comments: uri.queryParameters['comments'] == '1'),
    ['videos', final slug] when videos.any((v) => v.slug == slug) => VideoScreen(videos.firstWhere((v) => v.slug == slug), at: int.tryParse(uri.queryParameters['t'] ?? '') ?? 0),
    ['videos', ...] => const VideosScreen(),
    ['weather'] => const WeatherScreen(),
    ['cast', 'screen'] => const ScreenCastPage(),
    ['cast'] => CastScreen(code: uri.queryParameters['code'] ?? '', from: uri.queryParameters['from'] ?? ''),
    ['dashboard', ...final rest] => dashScreen(rest, uri.queryParameters),
    _ => moreScreen(parts, uri),
  };
}

/// লগইন ও ড্যাশবোর্ডের যে পাতা এখনো ওয়েবে, টিভিতে দেখানোর সময় সেগুলো ঢাকা থাকে
final _private = RegExp(r'^/(dashboard|login|signup|reset-password)(/|\?|#|$)');

Widget screenFor(String pathOrUrl) {
  final native = nativeScreen(pathOrUrl), web = SitePage(path: pathOrUrl);
  if (native != null) return native;
  return _private.hasMatch(pathOrUrl.startsWith('/') ? pathOrUrl : siteUri(pathOrUrl).path) ? TvPrivate(child: web) : web;
}

Future<void> openLink(BuildContext context, String pathOrUrl) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screenFor(pathOrUrl)));
