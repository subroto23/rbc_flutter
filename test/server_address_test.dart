import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/config/server_address.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/dash/server_address.dart';

const a = 'https://rbc-server.vercel.app', b = 'https://b.example.com', c = 'https://c.example.com';

/// চালু সার্ভার ও তারা কোথায় পাঠায়; তালিকায় না থাকলে সার্ভার নেই
class _Net implements HttpClientAdapter {
  _Net(this.up, {this.root, this.vercelGone = false});

  Map<String, Object?> up;
  String? root;
  bool vercelGone;
  final asked = <String>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? f) async {
    final url = '${o.uri}';
    asked.add(url);
    ResponseBody out(int code, Object? v, [Map<String, List<String>> h = const {}]) =>
        ResponseBody.fromString(jsonEncode(v), code, headers: {Headers.contentTypeHeader: [Headers.jsonContentType], ...h});
    if (url == ServerAddress.rootUrl) {
      if (root == null) throw DioException.connectionError(requestOptions: o, reason: 'blocked');
      return out(200, {'address': root});
    }
    if (!up.containsKey(o.uri.origin)) {
      if (vercelGone) return out(404, 'gone', {'x-vercel-error': ['DEPLOYMENT_NOT_FOUND']});
      throw DioException.connectionError(requestOptions: o, reason: 'no such host');
    }
    final next = up[o.uri.origin];
    if (o.uri.path == '/api/v1/server') return next == 404 ? out(404, {'message': 'নেই'}) : out(200, {'next': next});
    if (o.uri.path == '/api/v1/server/address') return out(200, {'address': b, 'verified': false, 'updatedBy': 'boss@x.y'});
    return out(200, {'from': o.uri.origin});
  }
}

void main() {
  late _Net net;
  String? saved;

  ServerAddress server() => ServerAddress(dio: Dio()..httpClientAdapter = net, read: () async => saved, write: (v) async => saved = v);
  Future<String> settle() async {
    final s = server();
    await s.load();
    await s.refresh();
    return s.address.value;
  }

  setUp(() => saved = null);

  test('stays where it is while nothing has changed, also on a server without this feature', () async {
    net = _Net({a: null}, root: a);
    expect(await settle(), a);
    net = _Net({a: 404}, root: a);
    expect(await settle(), a);
    expect(saved, isNull);
  });

  test('follows the address the super admin saved, and remembers it after the old server is gone', () async {
    net = _Net({a: b, b: c, c: null}, root: a);
    expect(await settle(), c);
    expect(saved, c);
    net = _Net({c: null}, root: a);
    expect(await settle(), c);
  });

  test('a phone that missed the change finds the server through server.json', () async {
    net = _Net({b: null}, root: b);
    expect(await settle(), b);
  });

  test('comes back when the address is removed again', () async {
    saved = b;
    net = _Net({a: null, b: null}, root: a);
    expect(await settle(), a);
  });

  test('offline, or when the new server does not answer, keeps the working address', () async {
    saved = b;
    net = _Net({});
    expect(await settle(), b);
    saved = null;
    net = _Net({a: b}, root: a);
    expect(await settle(), a);
  });

  test('two servers pointing at each other do not loop', () async {
    net = _Net({a: b, b: a}, root: a);
    await settle();
    expect(net.asked.length, lessThan(7));
  });

  test('only plain https addresses are accepted', () {
    expect(ServerAddress.clean(' https://B.example.com/ '), b);
    for (final bad in ['http://b.example.com', 'https://b.example.com/x', 'https://u:p@b.example.com', 'https://b.example.com:8443', 'https://b.example.com?x=1', 'b.example.com', '', null, 5]) {
      expect(ServerAddress.clean(bad), isNull, reason: '$bad');
    }
  });

  for (final gone in [false, true]) {
    test('a request to a server that is ${gone ? 'deleted from Vercel' : 'unreachable'} is repeated at the new address', () async {
      net = _Net({b: null}, root: b, vercelGone: gone);
      final api = ApiClient(Dio()..httpClientAdapter = net, server());
      final res = await Future.wait([api.get('/api/v1/news'), api.post('/api/v1/posts', data: {'x': 1})]);
      expect([for (final r in res) r.data['from']], [b, b]);
      expect(net.asked.where((u) => u == ServerAddress.rootUrl), hasLength(1));
      net.asked.clear();
      await api.get('/api/v1/other');
      expect(net.asked, ['$b/api/v1/other']);
    });
  }

  test('offline requests still fail, without asking again and again', () async {
    net = _Net({});
    final api = ApiClient(Dio()..httpClientAdapter = net, server());
    for (var i = 0; i < 3; i++) {
      await expectLater(api.get('/x$i'), throwsA(isA<DioException>()));
    }
    expect(net.asked.where((u) => u == ServerAddress.rootUrl), hasLength(1));
  });

  testWidgets('the super admin sees the saved address and whether it works', (t) async {
    ApiClient.instance.dio.httpClientAdapter = _Net({a: null}, root: a);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: ServerAddressTab())));
    await t.pumpAndSettle();
    expect(find.text(a), findsOneWidget);
    expect(find.text(b), findsOneWidget);
    expect(find.textContaining('পাওয়া যাচ্ছে না'), findsOneWidget);
    expect(find.text('শেষ পরিবর্তন: boss@x.y'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
