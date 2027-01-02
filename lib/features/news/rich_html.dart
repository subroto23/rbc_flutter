import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/features/news/html_fit.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';

/// সংবাদের সাজানো লেখা (.rich-content)। স্ক্রিপ্ট চলে না; লিংক অ্যাপের ভেতরে বা বাইরে খোলে।
class RichHtml extends StatelessWidget {
  const RichHtml(this.html, {super.key, this.s = 17.3, this.k = 1.85, this.paper});

  final String html;
  final double s, k;

  /// সাদা কাগজের নথিতে (নোটিশ) লেখার রং: থিম যা-ই হোক একই থাকে
  final Color? paper;

  static String _css(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) => HtmlWidget(
        fitHtml(html),
        textStyle: ts(s, lh: s * k, c: paper),
        enableCaching: true,
        factoryBuilder: _Factory.new,
        onTapUrl: (url) async {
          final full = url.startsWith('/') && !url.startsWith('//');
          final uri = Uri.tryParse(url);
          if (full || isOwnSite(url)) {
            await openLink(context, url);
          } else if (uri != null && const {'https', 'http', 'mailto', 'tel'}.contains(uri.scheme)) {
            await openOutside(url);
          }
          return true;
        },
        customStylesBuilder: (e) {
          final cls = e.classes;
          if (paper != null) {
            final own = switch (e.localName) {
              'h1' => const {'font-size': '30px', 'font-weight': '700', 'margin': '4px 0 14px', 'line-height': '1.35'},
              'h2' => const {'font-size': '24px', 'font-weight': '700', 'margin': '4px 0 10px', 'line-height': '1.4'},
              'h3' => const {'font-size': '20px', 'font-weight': '700', 'margin': '4px 0 8px', 'line-height': '1.4'},
              'p' => const {'margin': '0 0 10px'},
              'td' || 'th' => const {'border': '1px solid #9aa3b5', 'padding': '5px 9px'},
              'a' => const {'color': '#3742fa'},
              _ => null,
            };
            if (own != null) return own;
          }
          return switch (e.localName) {
            'h1' => const {'font-size': '24px', 'font-weight': '700', 'margin': '24px 0 12px', 'line-height': '1.35'},
            'h2' => const {'font-size': '20px', 'font-weight': '700', 'margin': '20px 0 8px', 'line-height': '1.4'},
            'h3' => const {'font-size': '18px', 'font-weight': '600', 'margin': '16px 0 8px', 'line-height': '1.5'},
            'a' => {'color': _css(C.brand)},
            'blockquote' => {'margin': '12px 0', 'padding': '4px 0 4px 16px', 'border-left': '4px solid ${_css(C.accent)}', 'color': _css(C.muted), 'font-style': 'italic'},
            'td' || 'th' => {'border': '1px solid ${_css(C.line)}', 'padding': '8px 12px'},
            'img' => const {'margin': '12px 0'},
            _ => {
                if (e.localName == 'p') 'margin': '8px 0',
                if (cls.contains('ql-align-center')) 'text-align': 'center',
                if (cls.contains('ql-align-right')) 'text-align': 'right',
                if (cls.contains('ql-align-justify')) 'text-align': 'justify',
                if (cls.contains('ql-indent-1')) 'padding-left': '2em',
                if (cls.contains('ql-indent-2')) 'padding-left': '4em',
              },
          };
        },
        customWidgetBuilder: (e) {
          if (const {'script', 'style', 'object', 'embed', 'form', 'input', 'button'}.contains(e.localName)) return const SizedBox.shrink();
          if (e.localName != 'iframe' && e.localName != 'video') return null;
          final src = e.attributes['src'] ?? e.querySelector('source')?.attributes['src'] ?? '', uri = Uri.tryParse(src.startsWith('//') ? 'https:$src' : src);
          if (uri == null || uri.scheme != 'https') return const SizedBox.shrink();
          return _Embed(uri);
        },
      );
}

class _Factory extends WidgetFactory {
  @override
  Widget? buildImageWidget(BuildTree tree, ImageSource src) {
    final url = src.url;
    if (!url.startsWith('http')) return super.buildImageWidget(tree, src);
    final photo = ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain, placeholder: (_, __) => const AspectRatio(aspectRatio: 1.6, child: PhotoSkeleton()), errorWidget: (_, __, ___) => const AspectRatio(aspectRatio: 1.6, child: DefaultPhoto())));
    // লিংকের ভেতরের ছবি চাপলে লিংকটিই খোলে
    for (var e = tree.element.parent; e != null; e = e.parent) {
      if (e.localName == 'a') return photo;
    }
    return TapPhoto(url, child: photo);
  }
}

/// ইউটিউব, ফেসবুক বা অন্য ভিডিও: ছবি দেখিয়ে নিজের অ্যাপে খোলা
class _Embed extends StatelessWidget {
  const _Embed(this.uri);

  final Uri uri;

  @override
  Widget build(BuildContext context) {
    final tube = uri.host.contains('youtube') && uri.pathSegments.length > 1 && uri.pathSegments.first == 'embed' ? uri.pathSegments[1] : null;
    return Padding(
      padding: pd(0, 12),
      child: Tap(
        label: 'ভিডিও খুলুন',
        onTap: () => openOutside(tube == null ? '$uri' : 'https://www.youtube.com/watch?v=$tube'),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: Colors.black),
              if (tube != null) CachedNetworkImage(imageUrl: 'https://i.ytimg.com/vi/$tube/hqdefault.jpg', fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox()),
              Center(child: box(const Center(child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40)), w: 64, h: 64, r: 64, bg: Colors.black54)),
            ]),
          ),
        ),
      ),
    );
  }
}
