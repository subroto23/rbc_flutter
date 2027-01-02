import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';
import 'package:rbc_flutter_professional/core/services/web_guard.dart';
import 'package:webview_flutter/webview_flutter.dart';

/*
 * স্লাইড আঁকার মঞ্চ। ওয়েবসাইট ও টিভি যে ইঞ্জিনে স্লাইড আঁকে, সেটিই অ্যাপের ভেতরে রাখা (assets/present),
 * তাই স্লাইড তিন জায়গাতেই হুবহু এক। ইন্টারনেটের কোনো পাতা খোলে না; সব বোতাম নেটিভ।
 */

class Slide {
  Slide(J j) : title = str(j['t']), note = str(j['n']), section = const {'cover', 'agenda'}.contains(j['k']) ? 'শুরু' : str(j['s']), divider = j['k'] == 'divider', color = _hex(str(j['c']));

  final String title, note, section;
  final bool divider;
  final Color color;

  static Color _hex(String s) => Color(0xFF000000 | (int.tryParse(s.replaceFirst('#', ''), radix: 16) ?? 0x3D4BD6));
}

class PujaType {
  PujaType(J j) : key = str(j['key']), label = str(j['label']), years = [for (final y in j['years'] is List ? j['years'] as List : const []) numOf(y).toInt()];

  final String key, label;
  final List<int> years;
}

class Stage extends ChangeNotifier {
  Stage() {
    _start();
  }

  void _start() {
    if (WebViewPlatform.instance == null) return;
    final made = web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF121027))
      ..addJavaScriptChannel('App', onMessageReceived: (m) => hear(m.message))
      ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: (r) => r.url.startsWith('file:') && r.url.contains('assets/present/') ? NavigationDecision.navigate : NavigationDecision.prevent))
      ..loadFlutterAsset('assets/present/index.html');
    _unwatch = WebGuard.watch(made, () {
      if (_gone) return;
      web = null;
      playing = ready = false;
      _ready = Completer<void>();
      const text = 'ফোনের মেমোরি কম থাকায় স্লাইড বন্ধ হয়ে গেছে। আবার চেষ্টা করুন।';
      if (_asked case final a? when !a.isCompleted) a.completeError(const UiError(text));
      error = text;
      notifyListeners();
    });
  }

  WebViewController? web;
  VoidCallback? _unwatch;
  List<int> years = const [];
  List<PujaType> types = const [];
  Map<String, (String, String)> decks = const {};
  List<Slide> slides = const [];
  List<String> _images = const [];
  int index = 0;
  bool ready = false, playing = false, _gone = false;
  String error = '';

  var _ready = Completer<void>();
  Completer<Object>? _asked;
  List<Uint8List> _pages = [];
  void Function(int done, int all)? _onPage;

  @override
  void dispose() {
    _gone = true;
    _unwatch?.call();
    super.dispose();
  }

  void _run(String name, [List<Object?> args = const []]) => unawaited(web?.runJavaScript('Stage.$name(${args.map(jsonEncode).join(',')})').catchError((Object e) => debugPrint('stage: $e')));

  /// মঞ্চ থেকে আসা খবর
  @visibleForTesting
  void hear(String text) {
    if (_gone) return;
    final m = mapOf(jsonDecode(text));
    switch (m['type']) {
      case 'ready':
        if (!_ready.isCompleted) _ready.complete();
        return;
      case 'meta':
        years = [for (final y in m['years'] is List ? m['years'] as List : const []) numOf(y).toInt()];
        types = [for (final t in maps(m['types'])) PujaType(t)];
        decks = {for (final e in mapOf(m['decks']).entries) e.key: (str(mapOf(e.value)['title']), str(mapOf(e.value)['desc']))};
        ready = true;
      case 'deck':
        slides = [for (final s in maps(m['slides'])) Slide(s)];
        _images = [for (final i in m['imgs'] is List ? m['imgs'] as List : const []) '$i'];
      case 'slide':
        index = numOf(m['i']).toInt();
      case 'full':
        return _answer(mapOf(m['deck']));
      case 'html':
        return _answer(str(m['html']));
      case 'page':
        _pages.add(base64Decode(str(m['jpg'])));
        _onPage?.call(_pages.length, slides.length);
        return;
      case 'pages':
        return _answer(_pages);
      case 'error':
        debugPrint('stage: ${m['text']}');
        if (_asked case final a? when !a.isCompleted) return a.completeError(const UiError('ফাইল তৈরি করা যায়নি, আবার চেষ্টা করুন'));
        error = 'স্লাইড তৈরি করা যায়নি';
    }
    notifyListeners();
  }

  void _answer(Object v) {
    if (_asked case final a? when !a.isCompleted) a.complete(v);
  }

  Future<R> _ask<R>(String name, [List<Object?> args = const [], Duration wait = const Duration(seconds: 20)]) async {
    final c = _asked = Completer<Object>();
    _run(name, args);
    try {
      return await c.future.timeout(wait, onTimeout: () => throw const UiError('স্লাইড তৈরি হতে বেশি সময় লাগছে, আবার চেষ্টা করুন')) as R;
    } finally {
      _asked = null;
    }
  }

  static Future<String> _dataUrl(String asset, String mime) async => 'data:$mime;base64,${base64Encode(Uint8List.sublistView(await rootBundle.load('assets/present/$asset')))}';

  /// সার্ভারের হিসাব মঞ্চে দেওয়া; এর পর বছর ও পূজার তালিকা জানা যায়
  Future<void> open(J data) async {
    error = '';
    if (web == null) _start();
    await _ready.future.timeout(const Duration(seconds: 20), onTimeout: () => throw const UiError('স্লাইডের পাতা খোলা যায়নি, আবার চেষ্টা করুন'));
    if (!ready) _run('font', [await _dataUrl('Kalpurush.woff2', 'font/woff2')]);
    _run('data', [data]);
  }

  void build(J opts) => _run('build', [opts]);
  void black(bool on) => _run('black', [on]);

  void go(int n) {
    if (slides.isEmpty) return;
    index = n % slides.length;
    _run('go', [index]);
    notifyListeners();
  }

  void play(bool on, int seconds) {
    playing = on;
    _run('play', [on, seconds]);
    notifyListeners();
  }

  /// টিভিতে পাঠানোর পুরো স্লাইড
  Future<J> deck() => _ask<J>('deck');

  Future<Map<String, String>> _pictures() async => {for (final i in {..._images, 'Logo.webp'}) i: await _dataUrl(i, 'image/webp')};

  /// ইন্টারনেট ছাড়া যেকোনো ব্রাউজারে চলার এক ফাইল
  Future<String> offline() async => _ask<String>('offline', [await rootBundle.loadString('assets/present/engine.js', cache: false), await _pictures()], const Duration(seconds: 60));

  /// প্রতিটি স্লাইডের ছবি (PDF-এর জন্য)
  Future<List<Uint8List>> pages(void Function(int done, int all) onPage) async {
    _pages = [];
    _onPage = onPage;
    try {
      return await _ask<List<Uint8List>>('pages', [await _pictures()], const Duration(minutes: 4));
    } finally {
      _onPage = null;
      _pages = [];
    }
  }
}

/// মঞ্চের পর্দা; এক সময়ে এক জায়গাতেই বসে
class StageView extends StatelessWidget {
  const StageView(this.stage, {super.key});

  final Stage stage;

  @override
  Widget build(BuildContext context) => stage.web == null ? const ColoredBox(color: Color(0xFF121027)) : WebViewWidget(controller: stage.web!);
}
