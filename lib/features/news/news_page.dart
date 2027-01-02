import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/news/news_data.dart';
import 'package:rbc_flutter_professional/features/news/news_list.dart';
import 'package:rbc_flutter_professional/features/news/rich_html.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';
import 'package:share_plus/share_plus.dart';

/// একটি সংবাদ
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key, required this.id, this.first});

  final String id;

  /// তালিকা থেকে এলে শিরোনাম ও ছবি সঙ্গে সঙ্গেই দেখা যায়
  final J? first;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  static final _cache = <String, J>{};
  late J? _post = _cache[widget.id];
  List<J> _others = const [];
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    NewsApi.list(limit: 9).then((d) {
      if (mounted) setState(() => _others = [for (final n in d.items) if (idOf(n) != widget.id) n].take(8).toList());
    }, onError: (_) {});
    try {
      final p = await NewsApi.one(widget.id);
      if (p.isEmpty) throw const UiError('সংবাদটি পাওয়া যায়নি');
      _cache[widget.id] = p;
      if (mounted) setState(() => _post = p);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _all() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NewsListScreen()));

  @override
  Widget build(BuildContext context) {
    final post = _post ?? widget.first, full = _post;
    final author = truthy(post?['createdBy']) ? str(post!['createdBy']) : AppConfig.appName;
    return WebScreen(
      title: 'সংবাদ',
      onRefresh: _load,
      right: [
        if (post != null) IconBtn(icon: 'share', iconSize: 19, size: 40, label: 'শেয়ার', onTap: () => Share.share('${post['title']}\n${AppConfig.websiteUrl}/post/view/${widget.id}')),
      ],
      children: [
        if (post != null) ...[
          pageTitle(str(post['title'])),
          gapH(16),
          box(
            wr([
              hs([Ic('user', size: 14, c: C.muted), fx(T(author, s: 14, c: C.muted))], gap: 6, min: true),
              hs([Ic('clock', size: 14, c: C.muted), T(newsDate(post), s: 14, c: C.muted)], gap: 6, min: true),
            ], gap: 16, run: 4),
            border: bottomLine(),
            p: po(b: 16),
          ),
          if (truthy(post['image'])) ...[
            gapH(24),
            ClipRRect(borderRadius: BorderRadius.circular(12), child: WholePhoto(str(post['image']).trim())),
            gapH(8),
            T('ছবি: $author', s: 12, c: C.muted, align: TextAlign.center),
          ],
          gapH(24),
        ],
        if (full != null)
          RichHtml(str(full['details']))
        else if (_error != null)
          loadFailed(_error!, _load)
        else
          vs([for (final w in const [1.0, .96, .9, .98, .6]) FractionallySizedBox(widthFactor: w, alignment: Alignment.centerLeft, child: const Skel(h: 16, r: 6))], gap: 12),
        if (_others.isNotEmpty) ...[
          gapH(40),
          panel(vs([
            sectionTitle('সর্বশেষ', more: _all),
            divided([
              for (final (i, n) in _others.indexed)
                Tap(
                  onTap: () => openNews(context, n),
                  child: Padding(
                    padding: po(t: i == 0 ? 0 : 12, b: i == _others.length - 1 ? 0 : 12),
                    child: hs([T(bn(i + 1), s: 24, lh: 24, w: 700, c: C.brandA(.75)), ex(T(str(n['title']), s: 14.9, lh: 20.5, w: 500, max: 2))], gap: 12, x: top),
                  ),
                ),
            ]),
          ])),
          gapH(56),
          sectionTitle('আরও পড়ুন', more: _all),
          for (final n in _others) Padding(padding: po(b: 20), child: NewsCard(n)),
        ],
      ],
    );
  }
}
