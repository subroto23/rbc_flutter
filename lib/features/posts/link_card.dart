import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:html/parser.dart' as html;
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart' show openOutside;
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

/*
 * পোস্ট ও কমেন্টের লেখার ভেতরের লিংক: চাপ দিলে খোলে, আর পোস্টে লিংকের ছবি-শিরোনামসহ কার্ড দেখায়।
 */

// "htttps://"-এর মতো হাতের ভুলও ধরা পড়ে
final _link = RegExp(r'(?:ht+ps?://|www\.)[^\s<>"“”‘’]+', caseSensitive: false);
final _tail = RegExp(r'[.,;:!?।)\]}]+$');

/// লেখার লিংকগুলো: কোথায় শুরু, কোথায় শেষ, আর খোলার ঠিকানা
List<({int start, int end, String url})> linksIn(String text) => [
      for (final m in _link.allMatches(text))
        if (_clean(m[0]!) case final raw when cleanLink(raw) != null) (start: m.start, end: m.start + raw.length, url: cleanLink(raw)!),
    ];

String _clean(String raw) {
  final cut = raw.replaceFirst(_tail, '');
  // উইকিপিডিয়ার মতো ঠিকানায় শেষের বন্ধনী লিংকেরই অংশ
  return raw.startsWith('$cut)') && cut.contains('(') ? '$cut)' : cut;
}

/// খোলার মতো পুরো ঠিকানা; ঠিক না হলে null
String? cleanLink(String raw) {
  var s = raw.trim();
  if (s.isEmpty || s.contains(RegExp(r'\s'))) return null;
  s = s.replaceFirstMapped(RegExp('^ht+p(s?)://', caseSensitive: false), (m) => 'http${m[1]!.toLowerCase()}://');
  if (!s.startsWith(RegExp('https?://'))) s = 'https://$s';
  final uri = Uri.tryParse(s);
  return uri == null || uri.userInfo.isNotEmpty || !RegExp(r'^[^.]+(\.[^.]+)+$').hasMatch(uri.host) ? null : s;
}

String? firstLink(String text) => linksIn(text).firstOrNull?.url;

/// লেখার একেবারে শেষে আলাদা লাইনে থাকা লিংকটি কার্ডেই দেখা যায়, তাই লেখা থেকে বাদ
String withoutCardLink(String text) {
  final all = linksIn(text);
  if (all.length != 1 || all.first.end != text.trimRight().length) return text;
  final before = text.substring(0, all.first.start);
  return before.trim().isEmpty || before.trimRight().length < before.length && before.substring(before.trimRight().length).contains('\n') ? before.trimRight() : text;
}

Future<void> openAnyLink(BuildContext context, String url) => isOwnSite(url) ? openLink(context, url) : openOutside(url);

/// লেখা, ভেতরের লিংকগুলো চাপ দিলে খোলে
class LinkText extends StatefulWidget {
  const LinkText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  State<LinkText> createState() => _LinkTextState();
}

class _LinkTextState extends State<LinkText> {
  final _taps = <TapGestureRecognizer>[];

  void _drop() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _drop();
    final spans = <InlineSpan>[];
    var at = 0;
    for (final l in linksIn(widget.text)) {
      final tap = TapGestureRecognizer()..onTap = () => openAnyLink(this.context, l.url);
      _taps.add(tap);
      spans
        ..add(TextSpan(text: widget.text.substring(at, l.start)))
        ..add(TextSpan(text: widget.text.substring(l.start, l.end), style: TextStyle(color: C.brand), recognizer: tap));
      at = l.end;
    }
    spans.add(TextSpan(text: widget.text.substring(at)));
    return Text.rich(TextSpan(children: spans), style: widget.style);
  }
}

/// একটি পাতার পরিচয়: শিরোনাম, ছবি, সাইট
class LinkInfo {
  const LinkInfo({this.title = '', this.image = '', this.tube = false});

  final String title, image;
  final bool tube;

  /// পরীক্ষায় নেট ছাড়া চালানোর জন্য
  @visibleForTesting
  static Future<LinkInfo> Function(String url)? fake;

  static final _seen = <String, Future<LinkInfo>>{};
  static final _done = <String, LinkInfo>{};

  static LinkInfo? ready(String url) => _done[url];
  static Future<LinkInfo> of(String url) => _seen[url] ??= (fake ?? _fetch)(url).then((v) => _done[url] = v, onError: (Object e) {
        debugPrint('link $url: $e');
        _seen.remove(url); // নেট ফিরলে আবার চেষ্টা
        return const LinkInfo();
      });

  static final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
    followRedirects: false,
    validateStatus: (s) => s != null && s < 400,
    headers: {'User-Agent': 'Mozilla/5.0 (Linux; Android) RBCApp link preview', 'Accept': 'text/html,application/xhtml+xml', 'Accept-Language': 'bn,en;q=0.8'},
  ));

  /// শুধু ইন্টারনেটের সাধারণ সাইট; ঘরের নেটওয়ার্কের যন্ত্রের ঠিকানায় কেউ লিংক দিয়ে অনুরোধ পাঠাতে পারে না
  @visibleForTesting
  static bool open(Uri u) =>
      u.scheme == 'https' && u.port == 443 && RegExp(r'\.[a-z][a-z0-9-]+$').hasMatch(u.host.toLowerCase()) && !RegExp(r'\.(local|lan|home|internal|localhost|arpa)$').hasMatch(u.host.toLowerCase());

  static String? tubeId(Uri u) {
    final host = u.host.toLowerCase(), parts = u.pathSegments;
    final id = host == 'youtu.be' || host == 'www.youtu.be'
        ? parts.firstOrNull
        : !(host == 'youtube.com' || host.endsWith('.youtube.com'))
            ? null
            : u.queryParameters['v'] ?? (parts.length > 1 && const {'shorts', 'live', 'embed'}.contains(parts[0]) ? parts[1] : null);
    return id != null && RegExp(r'^[\w-]{11}$').hasMatch(id) ? id : null;
  }

  static Future<LinkInfo> _fetch(String url) async {
    var uri = Uri.parse(url);
    if (uri.scheme == 'http') uri = uri.replace(scheme: 'https');
    final tube = tubeId(uri);
    if (tube != null) {
      final res = await _dio.getUri<Object?>(Uri.https('www.youtube.com', '/oembed', {'url': 'https://www.youtube.com/watch?v=$tube', 'format': 'json'}), options: Options(validateStatus: (_) => true));
      return LinkInfo(title: res.data is Map ? str((res.data as Map)['title']) : '', image: 'https://i.ytimg.com/vi/$tube/hqdefault.jpg', tube: true);
    }
    for (var hop = 0; hop < 5; hop++) {
      if (!open(uri)) return const LinkInfo();
      final res = await _dio.getUri<ResponseBody>(uri, options: Options(responseType: ResponseType.stream));
      final next = res.headers.value('location');
      if ((res.statusCode ?? 0) >= 300 && next != null) {
        res.data?.stream.listen((_) {}, onError: (_) {}).cancel();
        uri = uri.resolve(next);
        continue;
      }
      if (!'${res.headers.value('content-type')}'.contains('html')) {
        res.data?.stream.listen((_) {}, onError: (_) {}).cancel();
        return const LinkInfo();
      }
      // পরিচয় থাকে পাতার শুরুতেই; পুরো পাতা নামানো লাগে না
      final bytes = <int>[];
      await for (final part in res.data!.stream.timeout(const Duration(seconds: 8))) {
        bytes.addAll(part);
        if (bytes.length > 400000) break;
      }
      return parse(utf8.decode(bytes, allowMalformed: true), uri);
    }
    return const LinkInfo();
  }

  @visibleForTesting
  static LinkInfo parse(String page, Uri at) {
    final doc = html.parse(page);
    String meta(List<String> names) {
      for (final n in names) {
        for (final m in doc.querySelectorAll('meta')) {
          if ((m.attributes['property'] ?? m.attributes['name'])?.toLowerCase() == n && truthy(m.attributes['content']?.trim())) return m.attributes['content']!.trim();
        }
      }
      return '';
    }

    final og = meta(const ['og:title', 'twitter:title']);
    var title = (og.isNotEmpty ? og : doc.querySelector('title')?.text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    // লগইন চাওয়া পাতার শিরোনাম লিংকের পরিচয় নয়
    if (RegExp(r'^(log ?in|sign ?in|error|access denied|just a moment)\b', caseSensitive: false).hasMatch(title)) title = '';
    final raw = meta(const ['og:image:secure_url', 'og:image', 'twitter:image']);
    final image = raw.isEmpty ? null : Uri.tryParse(raw);
    final full = image == null ? '' : '${at.resolveUri(image)}'.replaceFirst('http://', 'https://');
    return LinkInfo(title: title, image: Photos.valid(full) && open(Uri.parse(full)) ? full : '');
  }
}

/// লিংকের কার্ড। পোস্টে নিজের ছবি থাকলে [small]: এক সারিতে ছোট।
class LinkCard extends StatefulWidget {
  const LinkCard(this.url, {super.key, this.small = false, this.typing = false});

  final String url;
  final bool small;

  /// লেখার সময়: ঠিকানাটি লেখা শেষ হওয়ার আগে আনা হয় না
  final bool typing;

  @override
  State<LinkCard> createState() => _LinkCardState();
}

class _LinkCardState extends State<LinkCard> {
  LinkInfo? _info;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(LinkCard old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) _load();
  }

  void _load() {
    _wait?.cancel();
    _info = LinkInfo.ready(widget.url);
    if (_info != null) return;
    widget.typing ? _wait = Timer(const Duration(milliseconds: 800), _fetch) : _fetch();
  }

  Future<void> _fetch() async {
    final url = widget.url;
    final v = await LinkInfo.of(url);
    if (mounted && url == widget.url) setState(() => _info = v);
  }

  static const _names = {'facebook.com': 'Facebook', 'fb.watch': 'Facebook', 'youtube.com': 'YouTube', 'youtu.be': 'YouTube', 'chat.whatsapp.com': 'WhatsApp গ্রুপ', 'wa.me': 'WhatsApp', 'maps.app.goo.gl': 'Google Maps', 'meet.google.com': 'Google Meet', 'drive.google.com': 'Google Drive', 'instagram.com': 'Instagram'};

  @override
  Widget build(BuildContext context) {
    final info = _info, host = Uri.parse(widget.url).host.toLowerCase().replaceFirst(RegExp(r'^(www|m|web)\.'), '');
    final image = info?.image ?? '', title = truthy(info?.title) ? info!.title : _names[host] ?? 'লিংকটি খুলুন';
    final words = vs([
      T(title, s: 15, lh: 21, w: 600, max: 2),
      T(host, s: 13, lh: 18, c: C.muted, max: 1),
    ], gap: 2);
    final big = !widget.small && image.isNotEmpty;
    final play = Center(child: Container(width: 54, height: 54, decoration: const BoxDecoration(color: Color(0xB3000000), shape: BoxShape.circle), child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34)));
    return Tap(
      onTap: () => openAnyLink(context, widget.url),
      label: 'লিংক খুলুন',
      child: box(
        big
            ? vs([
                if (info!.tube) AspectRatio(aspectRatio: 16 / 9, child: Stack(fit: StackFit.expand, children: [const ColoredBox(color: Colors.black), Image(image: Photos.of(image), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()), play])) else WholePhoto(image, zoom: false, tallest: 1),
                box(words, border: topLine(), p: pd(12, 10)),
              ])
            : hs([
                box(
                  image.isNotEmpty
                      ? Image(image: Photos.of(image), fit: BoxFit.contain, errorBuilder: (_, __, ___) => Center(child: Ic('link', size: 20, c: C.muted)))
                      : Center(child: Ic('link', size: 20, c: C.muted)),
                  w: image.isNotEmpty ? 92 : 52,
                  h: 62,
                  bg: C.surface2,
                ),
                ex(Padding(padding: pd(12, 8), child: words)),
              ]),
        bg: C.surface,
        bd: C.line,
        r: 12,
        clip: true,
      ),
    );
  }
}
