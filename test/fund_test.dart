import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/fund/fund_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/ui.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

class _Server implements HttpClientAdapter {
  _Server(this.reply);

  final (int, Object?) Function(RequestOptions) reply;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final (code, data) = reply(o);
    return ResponseBody.fromString(jsonEncode(data), code, headers: {'content-type': ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  // নকল সার্ভার থেকে নেওয়া নমুনা: একই তহবিল ম্যানেজার ও গ্রামবাসীর চোখে
  final fund = jsonDecode(File('test/fixtures/fund.json').readAsStringSync()) as Map;

  Future<void> open(WidgetTester t, (int, Object?) Function(RequestOptions) reply, String role) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 2400);
    addTearDown(t.view.reset);
    ApiClient.instance.dio.httpClientAdapter = _Server(reply);
    final auth = AuthController(identity: FakeIdentity()..uid = role, storage: MemoryStorage(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: role);
    await t.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(home: FundPage(id: role))));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  }

  (int, Object?) Function(RequestOptions) as_(String who) =>
      (o) => o.path.endsWith('/plan') ? (200, {'payload': {'items': [], 'can': {}}}) : (200, fund[who]);

  testWidgets('a manager can write and approve', (t) async {
    await open(t, as_('mgr'), 'rbc');
    expect(find.text('আয় লিখুন'), findsOneWidget);
    expect(find.text('অনুমোদন'), findsWidgets);
    await close(t);
  });

  testWidgets('a villager only sees the accounts', (t) async {
    await open(t, as_('vill'), 'villagers');
    expect(find.text('তহবিলে এখন আছে'), findsOneWidget);
    for (final hidden in ['আয় লিখুন', 'ব্যয় লিখুন', 'অনুমোদন', 'সুপার অ্যাডমিন']) {
      expect(find.text(hidden), findsNothing, reason: hidden);
    }
    await close(t);
  });

  testWidgets('a refused fund shows the reason and no figures', (t) async {
    await open(t, (_) => (403, {'message': 'এই হিসাব দেখার অনুমতি নেই'}), 'user');
    expect(find.text('এই হিসাব দেখার অনুমতি নেই'), findsWidgets);
    expect(find.text('তহবিলে এখন আছে'), findsNothing);
    await close(t);
  });

  test('fund links open the native pages', () {
    expect(nativeScreen('https://rbcweb.site/fund/abc#cash'), isA<FundPage>().having((p) => p.id, 'id', 'abc').having((p) => p.tab, 'tab', 'cash'));
    expect(nativeScreen('https://evil.com/fund'), isNull);
    expect(taka(1234567.5), '৳\u00A0১২,৩৪,৫৬৭.৫');
  });
}
