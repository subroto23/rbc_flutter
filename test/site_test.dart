import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/features/site/site_bridge.dart';

class FakeHost implements SiteBridgeHost {
  bool trusted = true;
  bool loginOk = true;
  final js = <String>[];
  final saved = <(String, String, List<int>)>[];
  final shared = <String>[];
  final notices = <String>[];
  var tokens = 0;

  @override
  Future<bool> isTrusted() async => trusted;
  @override
  Future<void> runJavaScript(String code) async => js.add(code);
  @override
  String? get uid => 'u1';
  @override
  Future<String> webToken() async => 'token${++tokens}';
  @override
  Future<bool> login() async => loginOk;
  @override
  Future<void> logout() async {}
  @override
  Future<bool> enablePanjikaNotify() async => false;
  @override
  Future<Directory> tempDir() async => Directory.systemTemp;
  @override
  Future<void> saveFile(File file, String name, String mime) async => saved.add((name, mime, await file.readAsBytes()));
  @override
  Future<void> shareFile(File file, String mime, String text) async => shared.add(text);
  @override
  Future<void> shareText(String text) async => shared.add(text);
  @override
  void notice(String text) => notices.add(text);
  @override
  void color(String css) {}
}

void main() {
  late FakeHost host;
  late SiteBridge bridge;
  setUp(() => bridge = SiteBridge(host = FakeHost()));

  Map<String, Object> part(int i, int total, List<int> bytes, {num size = 6}) =>
      {'key': 'k', 'index': i, 'total': total, 'size': size, 'name': 'রশিদ/১', 'mime': 'application/pdf', 'part': base64Encode(bytes)};
  Future<void> send(String type, Object? data, {String id = ''}) => bridge.handle(jsonEncode({'id': id, 'type': type, 'data': data}));

  test('only the club website counts as own', () {
    for (final ok in ['https://rbcweb.site/fund', 'https://www.rbcweb.site/', 'https://rbcweb.vercel.app/x']) {
      expect(isOwnSite(ok), isTrue, reason: ok);
    }
    for (final bad in [
      'http://rbcweb.site/', 'https://rbcweb.site.evil.com/', 'https://evil.com/rbcweb.site', 'https://rbcweb.site@evil.com/',
      'https://rbcweb.site:8443/', 'javascript:alert(1)', 'about:blank', null, '',
    ]) {
      expect(isOwnSite(bad), isFalse, reason: '$bad');
    }
    expect('${siteUri('//evil.com/x')}', isNot(contains('rbcweb')));
    expect('${siteUri('https://rbcweb.vercel.app/fund?a=1')}', 'https://rbcweb.site/fund?a=1');
  });

  test('the fund is hidden from ordinary members, as on the web', () {
    expect(SiteLinks.visible('user').map((l) => l.path), isNot(contains('/fund')));
    expect(SiteLinks.visible(null).map((l) => l.path), isNot(contains('/fund')));
    expect(SiteLinks.visible('villagers').map((l) => l.path), contains('/fund'));
  });

  test('a foreign page gets neither the session nor a token', () async {
    host.trusted = false;
    await send('session', null, id: '1');
    await send('webToken', null, id: '2');
    expect(host.js, isEmpty);
    expect(host.tokens, 0);
  });

  test('answers go back with their id; a refused login is a failure', () async {
    await send('session', null, id: "a'b");
    expect(host.js.single, contains('"a\'b", true, {"uid":"u1"}'));
    host.loginOk = false;
    await send('login', null, id: '9');
    expect(host.js.last, contains('"9", false'));
  });

  test('a file in parts is joined in order with a safe name', () async {
    await Future.wait([send('file', part(0, 2, [1, 2, 3])), send('file', part(1, 2, [4, 5, 6]))]);
    final (name, mime, bytes) = host.saved.single;
    expect(name, 'রশিদ ১.pdf');
    expect(mime, 'application/pdf');
    expect(Uint8List.fromList(bytes), [1, 2, 3, 4, 5, 6]);
  });

  test('a missing part saves nothing, and the next file still works', () async {
    await send('file', part(0, 3, [1]));
    await send('file', part(2, 3, [3]));
    expect(host.saved, isEmpty);
    expect(host.notices, hasLength(1));
    await send('file', part(0, 1, [7]));
    expect(host.saved, hasLength(1));
  });

  test('junk messages are ignored', () async {
    for (final raw in ['', '[]', '{', '"x"', 'null']) {
      await bridge.handle(raw);
    }
    expect(host.js, isEmpty);
  });

  test('file names cannot leave the folder or grow too long', () {
    expect(safeFileName('../../etc/passwd', ''), isNot(contains('/')));
    expect(safeFileName('', 'image/png'), 'rbc.png');
    expect(utf8.encode(safeFileName('ক' * 300, 'application/pdf')).length, lessThan(220));
  });
}
