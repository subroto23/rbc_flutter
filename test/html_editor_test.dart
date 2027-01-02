import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/news/html_fit.dart';
import 'package:rbc_flutter_professional/ui/html_editor.dart';
// ignore: depend_on_referenced_packages
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// assets/editor-এর পাতার বদলি: অ্যাপ কী পাঠায় আর উত্তর এলে কী করে
class _Page extends PlatformWebViewController {
  _Page(super.params) : super.implementation();

  static late _Page last;
  late void Function(JavaScriptMessage) hear;
  final ran = <String>[];
  String html = '<p>আগের লেখা</p>';

  void say(Map<String, Object?> m) => hear(JavaScriptMessage(message: jsonEncode(m)));

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams p) async => hear = p.onMessageReceived;
  @override
  Future<void> setPlatformNavigationDelegate(PlatformNavigationDelegate handler) async {}
  @override
  Future<void> loadFlutterAsset(String key) async => last = this;
  @override
  Future<void> runJavaScript(String js) async {
    ran.add(js);
    if (js == 'Editor.code()') say({'type': 'code', 'code': html, 'literal': false});
    if (js.startsWith('Editor.fill(')) say({'type': 'html', 'html': html = 'সাজানো:${jsonDecode(js.substring(12, js.length - 1))}'});
    if (js == 'Editor.ask()') say({'type': 'done', 'html': html});
  }
}

class _Delegate extends PlatformNavigationDelegate {
  _Delegate(super.params) : super.implementation();
  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback f) async {}
  @override
  Future<void> setOnPageFinished(PageEventCallback f) async {}
}

class _View extends PlatformWebViewWidget {
  _View(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Platform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(PlatformWebViewControllerCreationParams params) => _Page(params);
  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(PlatformNavigationDelegateCreationParams params) => _Delegate(params);
  @override
  PlatformWebViewWidget createPlatformWebViewWidget(PlatformWebViewWidgetCreationParams params) => _View(params);
}

void main() {
  setUpAll(() async {
    for (final (f, a) in const [('Kalpurush', 'Kalpurush'), ('Inter', 'Inter-600')]) {
      await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$a.ttf'))).load();
    }
  });
  setUp(() => WebViewPlatform.instance = _Platform());

  Future<List<String>> open(WidgetTester t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final done = <String>[];
    await t.pumpWidget(MaterialApp(home: Scaffold(body: HtmlEditor(value: '<p>আগের লেখা</p>', title: 'বিবরণ', onDone: done.add))));
    _Page.last.say({'type': 'ready'});
    await t.pump();
    return done;
  }

  testWidgets('HTML কোড বসিয়ে সরাসরি "হয়ে গেছে" চাপলেও কোডটি লেখায় বসে', (t) async {
    final done = await open(t);
    await t.tap(find.text('HTML কোড'));
    await t.pump();
    expect(find.text('<p>আগের লেখা</p>'), findsOneWidget);
    expect(t.getSize(find.byType(EditableText)).width, greaterThan(300));
    await t.enterText(find.byType(TextField), '<h2>নতুন "খবর"</h2>');
    await t.tap(find.text('হয়ে গেছে'));
    await t.pump(const Duration(seconds: 4));
    expect(done, ['সাজানো:<h2>নতুন "খবর"</h2>']);
  });

  testWidgets('কোড না বদলালে লেখায় হাত পড়ে না', (t) async {
    final done = await open(t);
    await t.tap(find.text('HTML কোড'));
    await t.pump();
    await t.tap(find.text('লেখা দেখুন'));
    await t.pump();
    expect(find.byType(TextField), findsNothing);
    expect(_Page.last.ran.where((r) => r.startsWith('Editor.fill')), isEmpty);
    await t.tap(find.text('হয়ে গেছে'));
    await t.pump(const Duration(seconds: 2));
    expect(done, ['<p>আগের লেখা</p>']);
  });

  testWidgets('"পেস্ট করুন" কপি করা কোড বসায়', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async => c.method == 'Clipboard.getData' ? {'text': '<b>ক</b>'} : null);
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await open(t);
    _Page.last.html = '';
    await t.tap(find.text('HTML কোড'));
    await t.pump();
    await t.tap(find.text('পেস্ট করুন'));
    await t.pump();
    await t.tap(find.text('লেখা দেখুন'));
    await t.pump();
    expect(_Page.last.ran.last, 'Editor.fill("<b>ক</b>")');
  });

  group('ওয়েবের সাজ অ্যাপে', () {
    test('সাধারণ লেখা একটুও বদলায় না', () {
      const html = '<p style="color:red">ক &amp; খ<br>গ</p>';
      expect(fitHtml(html), same(html));
    });
    test('পাশাপাশি ঘর পাশাপাশিই থাকে', () {
      final out = fitHtml('<div style="display:flex;gap:10px;padding:4px"><div style="flex:1 1 0%">১</div><div style="flex:1 1 0%">২</div></div>');
      expect(RegExp('<td').allMatches(out).length, 2);
      expect(out, allOf(contains('padding:4px'), isNot(contains('display:flex'))));
    });
    test('কলামের গ্রিড সারি ধরে ভাগ হয়, জায়গা বুঝে বসা গ্রিড নিচে নিচে', () {
      final out = fitHtml('<div style="display:grid;grid-template-columns:repeat(2, 1fr)"><p>১</p><p>২</p><p>৩</p></div>');
      expect(RegExp('<tr').allMatches(out).length, 2);
      expect(fitHtml('<div style="display:grid;grid-template-columns:repeat(auto-fit, minmax(200px, 1fr))"><p>১</p><p>২</p></div>'), isNot(contains('<td')));
      expect(fitHtml('<div style="display:flex;flex-direction:column"><p>১</p><p>২</p></div>'), isNot(contains('<td')));
    });
    test('রঙের ঢেউয়ের জায়গায় তার প্রথম রং, যাতে সাদা লেখা পড়া যায়', () {
      expect(fitHtml('<p style="color:white;background:linear-gradient(135deg, rgb(29, 78, 216), #7c3aed)">ক</p>'), contains('background-color:rgb(29, 78, 216)'));
      expect(fitHtml('<p style="background-image:linear-gradient(to right, teal 10%, blue)">ক</p>'), contains('background-color:teal'));
    });
  });
}
