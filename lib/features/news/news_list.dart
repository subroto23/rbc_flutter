import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/news/news_data.dart';
import 'package:rbc_flutter_professional/features/news/news_page.dart';
import 'package:rbc_flutter_professional/features/site/web_bits.dart';

void openNews(BuildContext context, J post) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NewsScreen(id: idOf(post), first: post)));

/// সংবাদের কার্ড
class NewsCard extends StatelessWidget {
  const NewsCard(this.post, {super.key});

  final J post;

  @override
  Widget build(BuildContext context) => Tap(
        onTap: () => openNews(context, post),
        child: box(
          vs([
            AspectRatio(aspectRatio: 1.6, child: FitImage(post['image'])),
            Padding(
              padding: pa(16),
              child: vs([
                T(str(post['title']), s: 18, lh: 24.75, w: 700, max: 2),
                T(plainText(truthy(post['excerpt']) ? post['excerpt'] : post['details'], 120), s: 14, c: C.muted, max: 2),
                Padding(
                  padding: po(t: 4),
                  child: hs([
                    Ic('clock', size: 12, c: C.muted),
                    T(newsDate(post), s: 12, c: C.muted),
                    if (truthy(post['createdBy'])) ex(T('· ${post['createdBy']}', s: 12, c: C.muted, max: 1)),
                  ], gap: 6),
                ),
              ], gap: 8),
            ),
          ]),
          bg: C.surface,
          bd: C.line,
          r: 16,
          clip: true,
        ),
      );
}

class NewsListScreen extends StatefulWidget {
  const NewsListScreen({super.key, this.page = 1, this.q = ''});

  final int page;
  final String q;

  @override
  State<NewsListScreen> createState() => _NewsListScreenState();
}

class _NewsListScreenState extends State<NewsListScreen> {
  static final _cache = <int, NewsPageData>{};
  final _scroll = ScrollController();
  late int _page = widget.page < 1 ? 1 : widget.page;
  late String _q = widget.q;
  late NewsPageData? _data = _q.isEmpty ? _cache[_page] : null;
  Object? _error;
  Timer? _wait;
  bool _busy = false;
  int _run = 0;

  String get _term => _q.trim();
  bool get _finding => _term.length >= 2;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final run = ++_run, term = _finding ? _term : '', page = _page, old = more ? _data : null;
    setState(() {
      _busy = true;
      _error = null;
      if (!more) _data = term.isEmpty ? _cache[page] : null;
    });
    try {
      final d = await NewsApi.list(skip: term.isEmpty ? (page - 1) * NewsApi.perPage : old?.items.length ?? 0, q: term);
      if (term.isEmpty) _cache[page] = d;
      if (mounted && run == _run) setState(() => _data = old == null ? d : (items: [...old.items, ...d.items], total: d.total));
    } catch (e) {
      if (mounted && run == _run) setState(() => _error = e);
    } finally {
      if (mounted && run == _run) setState(() => _busy = false);
    }
  }

  void _type(String v) {
    final was = _finding;
    setState(() => _q = v.length > 80 ? v.substring(0, 80) : v);
    _wait?.cancel();
    if (_finding || was) _wait = Timer(Duration(milliseconds: _finding ? 350 : 0), _load);
  }

  void _go(int page) {
    _page = page;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data, total = _cache.values.firstOrNull?.total ?? d?.total ?? 0, pages = ((d?.total ?? 0) / NewsApi.perPage).ceil();
    return WebScreen(
      title: 'সংবাদ',
      subtitle: 'ক্লাব ও গ্রামের খবর',
      scroll: _scroll,
      onRefresh: _load,
      children: [
        pageTitle('সকল সংবাদ', small: _page > 1 && !_finding ? '(পাতা ${bnDigits(_page)})' : null),
        gapH(12),
        Input(
          value: _q,
          hint: '${bn(total)}টি সংবাদের মধ্যে খুঁজুন… যেমন: পূজা, খেলা, সভা',
          r: 16,
          p: po(l: 8, r: 8, t: 13, b: 13),
          lead: Padding(padding: po(l: 16), child: Ic('search', size: 18, c: C.muted)),
          trail: _q.isEmpty ? null : IconBtn(icon: 'close', iconSize: 16, label: 'খোঁজা মুছুন', onTap: () => _type('')),
          onChanged: _type,
        ),
        if (_q.isNotEmpty && !_finding) Padding(padding: po(t: 8), child: T('অন্তত ২টি অক্ষর লিখুন', s: 12, c: C.muted)),
        gapH(24),
        if (d != null && (_finding || d.items.isNotEmpty))
          Padding(
            padding: po(b: 20),
            child: T(
              _finding
                  ? '“$_term” লিখে ${bn(d.total)}টি সংবাদ পাওয়া গেছে'
                  : 'মোট ${bn(d.total)}টি সংবাদ${pages > 1 ? ' · ${bn((_page - 1) * NewsApi.perPage + 1)}–${bn((_page - 1) * NewsApi.perPage + d.items.length)} দেখানো হচ্ছে' : ''}',
              s: 14,
              c: C.muted,
            ),
          ),
        if (d == null && _error != null) loadFailed(_error!, _load),
        if (d == null && _error == null) for (var i = 0; i < 3; i++) Padding(padding: po(b: 20), child: const Skel(h: 330, r: 16)),
        if (d != null && d.items.isEmpty)
          panel(
            vs([
              Center(child: iconBox('search', size: 48, icon_: 22, r: 16, bg: C.brandA(.08), c: C.brand)),
              gapH(12),
              T(_finding ? 'কোনো সংবাদ মেলেনি' : 'কোনো সংবাদ পাওয়া যায়নি।', w: 600, align: TextAlign.center),
              if (_finding) T('অন্য শব্দ বা বানানে চেষ্টা করুন', s: 14, c: C.muted, align: TextAlign.center),
            ]),
            p: pd(20, 48),
          ),
        if (d != null) for (final n in d.items) Padding(key: ValueKey(idOf(n)), padding: po(b: 20), child: NewsCard(n)),
        if (d != null && _finding && d.items.length < d.total)
          Center(
            child: Btn.ghost(_busy ? 'আনা হচ্ছে…' : 'আরও ${bn((d.total - d.items.length).clamp(0, NewsApi.perPage))}টি দেখান', busy: _busy, bg: C.surface, onTap: () => _load(more: true)),
          ),
        if (d != null && !_finding && pages > 1) Padding(padding: po(t: 20), child: _pager(pages)),
      ],
    );
  }

  Widget _pager(int pages) {
    Widget btn(String text, VoidCallback? f, {bool on = false, String? label}) => Opacity(
          opacity: f == null && !on ? .4 : 1,
          child: Tap(
            label: label,
            onTap: f,
            child: box(Center(widthFactor: 1, heightFactor: 1, child: T(text, s: 14, w: 600, c: on ? Colors.white : C.ink)), h: 40, bg: on ? C.solid : C.surface, bd: on ? C.solid : C.line, r: 12, p: pd(14, 9)),
          ),
        );
    return wr([
      btn('‹ আগের', _page > 1 ? () => _go(_page - 1) : null),
      for (final n in pagerList(_page, pages)) n == 0 ? T('…', c: C.muted) : btn(bnDigits(n), n == _page ? null : () => _go(n), on: n == _page, label: 'পাতা ${bnDigits(n)}'),
      btn('পরের ›', _page < pages ? () => _go(_page + 1) : null),
    ], gap: 8, m: WrapAlignment.center);
  }
}
