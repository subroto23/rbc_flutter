import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/services/web_guard.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
import 'package:rbc_flutter_professional/features/shell/app_menu.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

class InAppWebViewScreen extends StatefulWidget {
  const InAppWebViewScreen({super.key, required this.title, required this.url});

  final String title;
  final String url;

  @override
  State<InAppWebViewScreen> createState() => _InAppWebViewScreenState();
}

class _InAppWebViewScreenState extends State<InAppWebViewScreen> {
  WebViewController? _web;
  VoidCallback? _unwatch;
  int _progress = 0;
  String? _problem;

  @override
  void initState() {
    super.initState();
    C.theme.addListener(_paint);
    _open();
  }

  @override
  void dispose() {
    C.theme.removeListener(_paint);
    _unwatch?.call();
    super.dispose();
  }

  void _set(VoidCallback change) {
    if (mounted) setState(change);
  }

  /// অন্য সাইটের নিজের ডার্ক নেই, তাই হালকা পাতাকে উল্টে গাঢ় করা হয়; ছবি ও ভিডিও আগের রঙেই থাকে
  void _paint() {
    final web = _web;
    if (web == null) return;
    unawaited(web.setBackgroundColor(C.surface).catchError((Object _) {}));
    unawaited(web.runJavaScript(darkenJs(C.dark)).catchError((Object _) {}));
  }

  void _open() {
    _unwatch?.call();
    _problem = null;
    _progress = 0;
    // ফোনে WebView বন্ধ বা আপডেট চলতে থাকলে তৈরি হয় না
    if (WebViewPlatform.instance == null) {
      _problem = 'এই ফোনে পাতাটি অ্যাপের ভেতরে খোলা যাচ্ছে না';
      return;
    }
    final web = WebViewController()
      ..setBackgroundColor(C.surface)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _navigate,
        onProgress: (value) => _set(() => _progress = value),
        onPageFinished: (_) => _paint(),
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? false) _set(() => _problem = 'পাতাটি খোলা যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।');
        },
      ));
    _unwatch = WebGuard.watch(web, () => _set(() {
          _web = null;
          _problem = 'ফোনের মেমোরি কম থাকায় পাতাটি বন্ধ হয়ে গেছে';
        }));
    unawaited(_load(web));
    _web = web;
  }

  Future<void> _load(WebViewController web) async {
    try {
      await web.setJavaScriptMode(JavaScriptMode.unrestricted);
      await web.loadRequest(Uri.parse(widget.url));
    } catch (e) {
      debugPrint('web page: $e');
      _set(() {
        _web = null;
        _problem = 'এই ফোনে পাতাটি অ্যাপের ভেতরে খোলা যাচ্ছে না';
      });
    }
  }

  /// ফোন, ই-মেইল, WhatsApp-এর মতো লিংক যার যার অ্যাপে
  Future<NavigationDecision> _navigate(NavigationRequest r) async {
    final uri = Uri.tryParse(r.url);
    if (uri == null || const {'http', 'https', 'about', 'data', 'blob'}.contains(uri.scheme)) return NavigationDecision.navigate;
    unawaited(_outside(uri));
    return NavigationDecision.prevent;
  }

  Future<void> _outside(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (e) {
      debugPrint('link: $e');
    }
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('লিংকটি খোলা যায়নি')));
  }

  @override
  Widget build(BuildContext context) {
    final web = _web;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: 'রিফ্রেশ',
            onPressed: () => web == null || _problem != null ? setState(_open) : web.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          const MenuButton(),
        ],
      ),
      body: _problem != null || web == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_problem ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5)),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => setState(_open), child: const Text('আবার চেষ্টা')),
                  TextButton(onPressed: () => _outside(Uri.parse(widget.url)), child: const Text('ব্রাউজারে খুলুন')),
                ]),
              ),
            )
          : Stack(
              children: [
                WebViewWidget(controller: web),
                if (_progress < 100)
                  LinearProgressIndicator(
                    value: _progress / 100,
                    color: RbcColors.accent,
                    backgroundColor: RbcColors.surface,
                  ),
              ],
            ),
    );
  }
}

/// পাতা আগে থেকেই গাঢ় হলে কিছু করে না
String darkenJs(bool dark) => '''
(function () {
  var id = "rbc-dark", old = document.getElementById(id);
  if (old) old.remove();
  if (!$dark || !document.body) return;
  function light(el) {
    var m = getComputedStyle(el).backgroundColor.match(/[\\d.]+/g);
    if (!m || (m.length > 3 && +m[3] < .5)) return null;
    return (+m[0] * 299 + +m[1] * 587 + +m[2] * 114) / 1000 > 128;
  }
  var body = light(document.body), page = body === null ? light(document.documentElement) : body;
  if (page === false) return;
  var s = document.createElement("style");
  s.id = id;
  s.textContent = "html{filter:invert(.9) hue-rotate(180deg)!important;background:#fff!important}img,video,iframe,canvas,picture,svg image{filter:invert(1) hue-rotate(180deg)!important}picture img{filter:none!important}";
  document.head.appendChild(s);
})();''';
