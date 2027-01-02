import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/core/services/web_guard.dart';
import 'package:rbc_flutter_professional/core/theme/app_colors.dart';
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
    _open();
  }

  @override
  void dispose() {
    _unwatch?.call();
    super.dispose();
  }

  void _set(VoidCallback change) {
    if (mounted) setState(change);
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
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: _navigate,
        onProgress: (value) => _set(() => _progress = value),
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
