import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/dash/dash_page.dart';
import 'package:rbc_flutter_professional/features/dash/dues.dart';
import 'package:rbc_flutter_professional/features/dash/finance.dart';
import 'package:rbc_flutter_professional/features/dash/kit.dart';
import 'package:rbc_flutter_professional/features/dash/pad.dart';
import 'package:rbc_flutter_professional/features/dash/payslip.dart';

import 'package:rbc_flutter_professional/features/dash/tools.dart';
import 'auth_test.dart' show FakeIdentity, MemoryStorage;

/// সার্ভারের বদলে: নিজের তথ্য ঠিকমতো, বাকি সব খালি
class _Server implements HttpClientAdapter {
  _Server(this.me);

  Map<String, dynamic> me;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? _, Future<void>? __) async => ResponseBody.fromString(
        jsonEncode(o.path.contains('single/user') ? me : {'success': true, 'payload': <Object>[]}),
        200,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );

  @override
  void close({bool force = false}) {}
}

AppUser _user(String email, String role) => AppUser(email: email, name: email, photo: '', token: 'x', role: role);
Me _me(String role, [List<String> perms = const []]) => Me({'_id': '1', 'role': role, 'effectivePermissions': perms});
List<String> _open(Me me) => [for (final h in hubs) if (h.open(me)) h.label];

void main() {
  test('রোল অনুযায়ী বিভাগ', () {
    final admin = _open(_me('admin')), club = _open(_me('rbc')), guest = _open(_me('user'));
    expect(admin, containsAll(['আয়-ব্যয়', 'বকেয়া ও চাঁদা', 'পূজার প্রণামী', 'সদস্য ও যোগাযোগ', 'সাইট সেটিংস']));
    expect(club, isNot(contains('সদস্য ও যোগাযোগ')));
    expect(guest, isNot(contains('আয়-ব্যয়')));
    final finance = findHub('finance')!.$1;
    expect([for (final t in finance.tabsFor(_me('rbc'))) t.key], ['earns', 'spends']);
    expect([for (final t in finance.tabsFor(_me('admin'))) t.key], contains('add-earn'));

    // নোটিশের অনুমতি পেলে শুধু নোটিশ: রশিদ আলাদা অনুমতি, কিছু না পেলে বিভাগটিই নেই
    final tools = findHub('tools')!.$1;
    List<String> tabs(String role, [List<String> perms = const []]) => [for (final t in tools.tabsFor(_me(role, perms))) t.key];
    expect(tools.open(_me('user')), isFalse);
    expect(tabs('user', ['documents:create']), ['notice']);
    expect(tabs('user', ['documents:read', 'documents:create']), ['notice', 'history']);
    expect(tabs('user', ['receipts:create']), ['payslip']);
    expect(tabs('admin'), ['notice', 'payslip', 'history', 'links']);
  });

  test('প্যাডের পাতা ভাগ: কোনো সারি বাদ বা দুবার নয়', () {
    final pages = planPages(height: 500, top: 100, thead: 30, carry: 25, foot: 40, meta: 20, rows: List.filled(40, 24));
    expect(pages.first.$1, 0);
    expect(pages.last.$2, 40);
    for (var i = 1; i < pages.length; i++) {
      expect(pages[i].$1, pages[i - 1].$2);
    }
    expect(planPages(height: 500, top: 100, thead: 30, carry: 0, foot: 0, meta: 0, rows: const []), [(0, 0)]);
    expect(planPages(height: 100, top: 50, thead: 30, carry: 0, foot: 0, meta: 0, rows: const [900, 900]), [(0, 1), (1, 2)]);
  });

  test('হিসাব', () {
    final s = FinSum.from([{'v': '100', 'type': 'ক', 'catagory': 'club'}, {'v': 50, 'type': 'খ', 'catagory': 'village'}], 'v');
    expect([s.total, s.t('ক'), s.others(const ['ক']), s.cat['village']], [150, 100, 50, 50]);
    expect([monthsFor(150, 50), monthsFor(100, 100), monthsFor(5, 50)], [3, 1, 0]);
    expect(remainingOf({'fixedTk': 100, 'paidTk': '150'}), 0);
    expect(pronamiHtml([('<ক>', '১০')]), contains('&lt;ক&gt;'));
  });

  test('রশিদের সারি', () {
    final now = DateTime(2027, 1, 1);
    SlipRow m(int month, int year) => monthlySlip(fromMonth: 11, fromYear: 2026, toMonth: month, toYear: year, amount: 50, now: now);
    expect([m(1, 2027).due, m(11, 2026).due, m(3, 2027).due], [0, 100, -100]);
    expect(m(11, 2026).status, 'মাসিক চাঁদা 2 মাস বকেয়া');
    final o = otherSlip(label: 'ক', year: '2027', total: 500, amount: 200);
    expect(o.due, 300);
    final d = SlipData(invoice: 1, date: '2027-01-01', rows: [o, m(3, 2027)]);
    expect([d.paid, d.due], [250, 300]);
  });

  testWidgets('অন্য কেউ লগইন করলে আগের জনের বিভাগ আর দেখা যায় না', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 2200);
    addTearDown(t.view.reset);
    final server = _Server({'_id': '1', 'email': 'boss@x.y', 'name': 'বস', 'role': 'admin'});
    ApiClient.instance.dio.httpClientAdapter = server;
    final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})..user = _user('boss@x.y', 'admin');
    await t.pumpWidget(ChangeNotifierProvider.value(value: auth, child: const MaterialApp(home: DashHome())));
    await t.pumpAndSettle();
    expect(find.text('সাইট সেটিংস'), findsOneWidget);

    server.me = {'_id': '2', 'email': 'guest@x.y', 'name': 'অতিথি', 'role': 'user'};
    auth
      ..user = _user('guest@x.y', 'user')
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      ..notifyListeners();
    await t.pump();
    expect(find.text('সাইট সেটিংস'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('অতিথি'), findsOneWidget);
    expect(find.text('সাইট সেটিংস'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('যোগ করার ফর্ম থেকে Back চাপলে তালিকায় ফেরে, অনুমতি না থাকলে বোতাম নেই', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    Future<void> show(String role) async {
      MeStore.now.value = null;
      ApiClient.instance.dio.httpClientAdapter = _Server({'_id': role, 'email': '$role@x.y', 'name': 'ক', 'role': role});
      final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})..user = _user('$role@x.y', role);
      await t.pumpWidget(ChangeNotifierProvider.value(key: ValueKey(role), value: auth, child: MaterialApp(home: dashScreen(['finance'], const {}))));
      await t.pumpAndSettle();
    }

    await show('admin');
    await t.tap(find.text('যোগ করুন'));
    await t.pumpAndSettle();
    await t.tap(find.text('ব্যয় যোগ'));
    await t.pumpAndSettle();
    expect(find.text('ব্যয় সংরক্ষণ করুন'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('আয়ের তালিকা'), findsOneWidget);

    await show('rbc');
    expect(find.text('আয়ের তালিকা'), findsOneWidget);
    expect(find.text('যোগ করুন'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  test('নোটিশের শিরোনাম বিষয় থেকে, না থাকলে শুরুর লেখা থেকে', () {
    expect(noticeTitle('<h1>নোটিশ</h1><p><b>বিষয়ঃ</b> মাসিক সভা। সবাই আসবেন</p>', 'নোটিশ'), 'মাসিক সভা');
    expect(noticeTitle('<h1>নোটিশ</h1><p>আগামীকাল সভা</p>', 'নোটিশ'), 'আগামীকাল সভা');
    expect(htmlText('<p>ক &amp; খ</p><script></script>'), 'ক & খ');
  });

  test('অগ্রিম চাঁদা বকেয়া হিসেবে দেখায় না', () {
    final now = DateTime(2016, 3);
    expect(dueMonthsOf({'payment': [List.filled(3, 50), List.filled(9, 50)], 'monthCount': 3}, now: now), 3);
    expect(dueMonthsOf({'payment': [List.filled(5, 50), List.filled(12, 50)], 'monthCount': 2}, now: now), 0);
  });
}
