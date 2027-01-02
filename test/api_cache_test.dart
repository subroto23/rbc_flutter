import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';

class _Counter implements HttpClientAdapter {
  int calls = 0;
  bool fail = false;
  Duration slow = Duration.zero;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? _, Future<void>? __) async {
    calls++;
    await Future<void>.delayed(slow);
    return ResponseBody.fromString('{"n":$calls,"list":[1]}', fail ? 500 : 200, headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Counter server;
  late ApiCache cache;
  late Dio dio;
  var now = DateTime(2027);

  setUp(() {
    now = DateTime(2027);
    server = _Counter();
    cache = ApiCache(now: () => now);
    dio = Dio(BaseOptions(baseUrl: 'http://x'))
      ..httpClientAdapter = server
      ..interceptors.add(cache);
  });

  Future<int> get(String p) async => (await dio.get<Map<String, dynamic>>(p)).data!['n'] as int;

  test('একই তথ্য একবারই আনা হয়, আলাদা ঠিকানা আলাদা', () async {
    expect([await get('/api/v1/earns?page=1'), await get('/api/v1/earns?page=1'), await get('/api/v1/earns?page=2')], [1, 1, 2]);
  });

  test('রাখা তথ্য পাতা বদলালেও নষ্ট হয় না', () async {
    final r = await dio.get<Map<String, dynamic>>('/a');
    (r.data!['list'] as List).add(2);
    expect((await dio.get<Map<String, dynamic>>('/a')).data!['list'], [1]);
  });

  test('তহবিলের প্রশ্ন ও জবাব কখনো রাখা হয় না', () async {
    expect([await get('/api/v1/funds/1/questions'), await get('/api/v1/funds/1/questions')], [1, 2]);
  });

  test('কিছু লেখা হলে, সময় পেরোলে বা রিফ্রেশে নতুন আসে', () async {
    expect(await get('/a'), 1);
    await dio.post<dynamic>('/a');
    expect(await get('/a'), 3);
    now = now.add(const Duration(minutes: 11));
    expect(await get('/a'), 4);
    cache.clear();
    expect(await get('/a'), 5);
  });

  test('তহবিলের টাকা ৩০ সেকেন্ডের বেশি পুরনো দেখায় না', () async {
    expect(await get('/api/v1/funds/1'), 1);
    now = now.add(const Duration(seconds: 31));
    expect(await get('/api/v1/funds/1'), 2);
  });

  test('লগইন, ইতিহাস ও ভুল উত্তর রাখা হয় না', () async {
    expect([await get('/api/auth/single/user'), await get('/api/auth/single/user')], [1, 2]);
    expect([await get('/api/v1/audit?page=1'), await get('/api/v1/audit?page=1')], [3, 4]);
    server.fail = true;
    await expectLater(get('/b'), throwsA(isA<DioException>()));
    server.fail = false;
    expect(await get('/b'), 6);
  });

  test('লগআউটের সময় চলতে থাকা উত্তর রাখা হয় না', () async {
    server.slow = const Duration(milliseconds: 40);
    final pending = get('/mine');
    await Future<void>.delayed(const Duration(milliseconds: 15));
    cache.pages['x'] = {};
    cache.forget();
    await pending;
    expect(await get('/mine'), 2);
    expect(cache.pages, isEmpty);
  });
}
