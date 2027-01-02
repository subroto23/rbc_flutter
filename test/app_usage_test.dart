import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/app_usage.dart';
import 'package:rbc_flutter_professional/features/dash/app_usage.dart';

class _Server implements HttpClientAdapter {
  final seen = <RequestOptions>[];
  Object? body;
  bool down = false;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? _, Future<void>? __) async {
    seen.add(o);
    if (down) throw DioException(requestOptions: o, type: DioExceptionType.receiveTimeout);
    return ResponseBody.fromString(jsonEncode(body), 200, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('অ্যাপের ভার্সন যায়; সামনে এলে ঘণ্টায় একবার, লগইন থাকলে তবেই', () async {
    final server = _Server(), api = ApiClient(Dio(BaseOptions(baseUrl: 'http://x'))..httpClientAdapter = server);
    var now = DateTime(2027, 1, 2, 10), inside = false;
    api.signedIn = () => inside;
    final usage = AppUsage(api: api, now: () => now, version: () async => '2.20.0');
    await usage.start();

    now = now.add(const Duration(hours: 2));
    await usage.back();
    expect(server.seen, isEmpty);

    inside = true;
    server.down = true;
    await usage.back();
    server.down = false;
    await usage.back();
    await usage.back();
    expect(server.seen.length, 2); // নেট না থাকায় একবার, তারপর একবার
    expect(server.seen.last.path, '/api/v1/app-usage/open');
    expect(server.seen.last.headers['user-agent'], 'RBC-App/2.20.0');
  });

  testWidgets('হিসাবের পাতা', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 900);
    addTearDown(t.view.reset);
    final day = DateTime.utc(2027, 1, 2);
    ApiClient.instance.dio.httpClientAdapter = _Server()
      ..body = {
        'total': 64, 'today': 12, 'week': 41, 'month': 58, 'accounts': 120, 'since': '2027-01-02', //
        'days': [for (var i = 29; i >= 0; i--) {'day': day.subtract(Duration(days: i)).toIso8601String().substring(0, 10), 'n': i == 0 ? 12 : i % 9}],
        'versions': [{'version': '2.20.0', 'n': 50}, {'version': '', 'n': 8}],
      };
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AppUsageTab())));
    await t.pumpAndSettle();
    for (final s in ['১২ জন', '৪১ জন', '৫৮ জন', '৬৪ জন', '২.২০.০', '২.১৯ বা তার আগের']) {
      expect(find.textContaining(s), findsWidgets, reason: s);
    }
    expect(t.takeException(), isNull);
  });
}
