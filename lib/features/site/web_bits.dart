import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/features/fund/shell.dart';
import 'package:rbc_flutter_professional/shared/widgets/pull_refresh.dart';

/*
 * ওয়েবের সাধারণ পাতার (সংবাদ, ভিডিও, আবহাওয়া, ড্যাশবোর্ড) ছোট ছোট অংশ।
 */

/// উপরে হেডার, নিচে টেনে হালনাগাদ করা যায় এমন পাতা
class WebScreen extends StatelessWidget {
  const WebScreen({super.key, required this.title, this.subtitle, this.right = const [], required this.children, this.onRefresh, this.scroll, this.p, this.foot});

  final String title;
  final String? subtitle;
  final List<Widget> right, children;
  final Future<void> Function()? onRefresh;
  final ScrollController? scroll;
  final EdgeInsets? p;

  /// নিচে আটকে থাকা অংশ
  final Widget? foot;

  @override
  Widget build(BuildContext context) => WebFrame(
        child: Builder(builder: (context) {
          // কিবোর্ড উঠলে লেখার ঘর ঢাকা পড়ে না
          final keys = MediaQuery.viewInsetsOf(context).bottom;
          final list = ListView(
            controller: scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: (p ?? po(l: 16, r: 16, t: 20, b: 40)) + po(b: foot == null ? MediaQuery.paddingOf(context).bottom : 0),
            children: children,
          );
          return Padding(
            padding: po(b: keys),
            child: Column(children: [
              TopBar(title: title, subtitle: subtitle, onBack: () => Navigator.maybePop(context), right: right),
              ex(onRefresh == null ? list : PullRefresh(onRefresh: onRefresh!, color: C.brand, child: list)),
              if (foot != null) foot!,
            ]),
          );
        }),
      );
}

/// .page-title: শিরোনাম ও নিচে রঙিন দাগ
Widget pageTitle(String text, {String? small, double lh = 30}) => vs([
      TR([b(text), if (small != null) sp(' $small', s: 18, c: C.muted)], s: 24, lh: lh),
      gapH(8),
      box(null, w: 56, h: 4, r: 9, grad: LinearGradient(colors: [C.accent, C.gold])),
    ], x: left);

/// .section-title
Widget sectionTitle(String text, {VoidCallback? more}) => Container(
      margin: po(b: 20),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line, width: 2))),
      child: hs([
        Container(
          padding: po(b: 8),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.accent, width: 2))),
          child: T(text, s: 20, lh: 27.5, w: 700),
        ),
        ex(const SizedBox()),
        if (more != null) Tap(onTap: more, child: hs([T('সব দেখুন', s: 14, w: 600, c: C.brand), Ic('arrowRight', size: 14, c: C.brand)], gap: 2, min: true)),
      ]),
    );

/// .widget
Widget panel(Widget child, {EdgeInsets? p, Color? bd}) => box(child, bg: C.surface, bd: bd ?? C.line, r: 16, p: p ?? pa(20));

/// .chip; রং: brand, accent, muted, plain, success, danger
Widget chip(String text, [String tone = 'brand', String? icon]) {
  final (Color c, Color bg) = switch (tone) {
    'accent' => (dl(const Color(0xFF9A3412), C.accent), C.accent.withValues(alpha: .14)),
    'success' => (dl(const Color(0xFF166534), C.success), C.success.withValues(alpha: .12)),
    'danger' => (dl(const Color(0xFF991B1B), C.danger), C.danger.withValues(alpha: .12)),
    'plain' => (C.muted, Colors.transparent),
    'muted' => (C.muted, C.ink.withValues(alpha: .07)),
    _ => (C.brand, C.brandA(.12)),
  };
  return box(hs([if (icon != null) Ic(icon, size: 13, c: c), T(text, s: 12, w: 600, c: c)], gap: 4, min: true), bg: bg, r: 99, p: pd(10, 4));
}

/// পুরো ছবি দেখা যায়, খালি জায়গায় তারই ঝাপসা রূপ (ওয়েবের FitImage)
class FitImage extends StatelessWidget {
  const FitImage(this.src, {super.key});

  final Object? src;

  @override
  Widget build(BuildContext context) {
    final url = str(src).trim();
    final none = box(Center(child: Ic('image', size: 28, c: C.muted)), bg: C.ink.withValues(alpha: .05));
    if (!url.startsWith('https://') && !url.startsWith('http://')) return none;
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: C.ink.withValues(alpha: .06)),
      ClipRect(
        child: Transform.scale(
          scale: 1.1,
          child: Opacity(
            opacity: .7,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: CachedNetworkImage(imageUrl: url, memCacheWidth: 64, fit: BoxFit.cover, errorWidget: (_, __, ___) => const SizedBox()),
            ),
          ),
        ),
      ),
      CachedNetworkImage(imageUrl: url, fit: BoxFit.contain, fadeInDuration: const Duration(milliseconds: 260), placeholder: (_, __) => const PhotoSkeleton(), errorWidget: (_, __, ___) => const DefaultPhoto()),
    ]);
  }
}

/// আনা যায়নি: কারণ ও আবার চেষ্টার বোতাম
Widget loadFailed(Object error, VoidCallback retry) => panel(
      vs([
        T(errText(error).isEmpty ? 'তথ্য আনা যায়নি' : errText(error), w: 600, align: TextAlign.center),
        gapH(4),
        T('ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।', s: 14, c: C.muted, align: TextAlign.center),
        gapH(16),
        Center(child: Btn('আবার চেষ্টা করুন', onTap: retry, p: pd(20, 10), s: 14)),
      ]),
      p: pd(20, 48),
    );
