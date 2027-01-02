import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/fund/fund_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/ui/ui.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage, jwt;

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

  Future<void> open(WidgetTester t, (int, Object?) Function(RequestOptions) reply, String role, [Widget? page]) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 2400);
    addTearDown(t.view.reset);
    ApiClient.instance.dio.httpClientAdapter = _Server(reply);
    final auth = AuthController(identity: FakeIdentity()..uid = role, storage: MemoryStorage(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt(role), role: role);
    await t.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(navigatorKey: RbcFirebaseNotificationService.navigatorKey, home: page ?? FundPage(id: role))));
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

  /// আয় লেখার ফর্ম খুলে সংরক্ষণ করলে সার্ভারে যা যায়
  Future<List<(String, Object?)>> income(WidgetTester t, Future<void> Function() fill, {Map<String, Object?>? campaign, bool noList = false}) async {
    final sent = <(String, Object?)>[];
    final data = jsonDecode(jsonEncode(fund['mgr'])) as Map;
    final payload = data['payload'] as Map;
    if (campaign != null) (payload['event'] as Map)['campaign'] = campaign;
    if (noList) {
      (payload['event'] as Map).remove('campaign');
      payload['pledges'] = [];
    }
    ApiClient.instance.cache.clear();
    await open(t, (o) {
      if (o.method != 'GET' && o.path.contains('/funds/')) {
        sent.add((o.path.split('/funds/').last, o.data));
        return (201, {'payload': o.path.endsWith('/pledges') ? [{'_id': 'new1', 'name': 'নতুন দাতা'}] : {'_id': 'x'}});
      }
      return o.path.endsWith('/plan') ? (200, {'payload': {'items': [], 'can': {}}}) : (200, data);
    }, 'rbc');
    await t.tap(find.text('আয় লিখুন'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('গ্রামবাসীর চাঁদা ও প্রণামী'), findsOneWidget);
    expect(find.text('প্রণামী'), findsNothing);
    await fill();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('সংরক্ষণ'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await close(t);
    return sent;
  }

  Finder box(String hint) => find.ancestor(of: find.text(hint), matching: find.byType(TextField)).first;
  Future<void> type(WidgetTester t, String hint, String text) async {
    await t.tap(box(hint));
    await t.pump(const Duration(milliseconds: 200));
    await t.enterText(box(hint), text);
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('a villager is picked from the pronami list and paid there', (t) async {
    final sent = await income(t, () async {
      await type(t, 'প্রণামীর তালিকা থেকে নাম খুঁজুন', 'গোপাল');
      await t.tap(find.text('গোপাল সরকার').last);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('আগে জমা'), findsOneWidget);
      await t.tap(find.textContaining('বাকি পুরোটা দিলেন'));
    });
    expect(sent, hasLength(1));
    expect(sent.single.$1, endsWith('/pledges/6b37b2e83d4b19ac3aed2cc1/pay'));
    expect((sent.single.$2 as Map)['amount'], 750);
  });

  testWidgets('a new name joins the list before the payment', (t) async {
    final sent = await income(t, () async {
      await type(t, 'প্রণামীর তালিকা থেকে নাম খুঁজুন', 'নতুন দাতা');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('নতুন নাম হিসেবে তালিকায় যোগ করুন'));
      await t.pump(const Duration(milliseconds: 300));
      await type(t, 'ধার্য কত (ঐচ্ছিক)', '300');
      await type(t, '০', '100');
    });
    expect([for (final s in sent) s.$1.split('/').skip(1).join('/')], ['pledges', 'pledges/new1/pay']);
    expect((sent.first.$2 as Map)['pledges'], [{'name': 'নতুন দাতা', 'amount': 300}]);
  });

  testWidgets('an old free-typed entry is moved onto the list', (t) async {
    final sent = <(String, Object?)>[];
    ApiClient.instance.cache.clear();
    await open(t, (o) {
      if (o.method != 'GET' && o.path.contains('/funds/')) sent.add((o.path.split('/funds/').last, o.data));
      if (o.path.endsWith('/unlisted')) {
        return (200, {'payload': [for (final (id, name) in [('e1', 'রতন  দাস'), ('e2', 'রতন')]) {'_id': id, 'party': name, 'amount': 200, 'date': '2027-01-01', 'source': 'pronami', 'holder': 'মানিক'}]});
      }
      return o.path.endsWith('/plan') ? (200, {'payload': {'items': [], 'can': {}}}) : (200, fund['mgr']);
    }, 'rbc');
    Future<void> tap(Finder f) async {
      await t.tap(f);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    }

    // পরীক্ষার ফন্ট আসল ফন্টের চেয়ে অনেক চওড়া, তাই পর্দাও চওড়া
    t.view.physicalSize = const Size(700, 2400);
    await t.pump();
    await tap(find.text('চাঁদা').last);
    await tap(find.text('মেলান'));
    // শুধু হুবহু একই নাম নিজে থেকে বসে; অন্যটিতে বোতাম কাজ করে না
    await tap(find.text('নিন').last);
    expect(find.textContaining('নামে নেবেন?'), findsNothing);
    await tap(find.text('নিন').first);
    expect(find.textContaining('রতন দাস-এর নামে নেবেন?'), findsOneWidget);
    await tap(find.text('তালিকায় নিন').last);
    await close(t);
    expect(sent.single.$1, endsWith('/entries/e1/to-pronami'));
    expect(sent.single.$2, {'pledgeId': '6b37b2e83d4b19ac3aed2cc0'});
  });

  testWidgets('without a name, or with a closed or missing list, nothing is sent', (t) async {
    expect(await income(t, () => type(t, '০', '100')), isEmpty);
    expect(await income(t, () async {
      await type(t, '০', '100');
      await type(t, 'প্রণামীর তালিকা থেকে নাম খুঁজুন', 'গোপা');
    }), isEmpty, reason: 'half typed name');
    expect(await income(t, () => type(t, '০', '100'), campaign: {'title': 'x', 'status': 'closed'}), isEmpty);
    expect(await income(t, () async {
      await type(t, '০', '100');
      expect(find.text('প্রণামীর তালিকা খুলতে যান'), findsOneWidget);
    }, noList: true), isEmpty);
  });

  testWidgets('a viewer asks about one entry and the team answers without seeing who asked', (t) async {
    final sent = <(String, String, Object?)>[];
    Map<String, Object?>? q;
    (int, Object?) Function(RequestOptions) server(String who) => (o) {
          final p = o.path.split('/funds/').last, team = who == 'mgr';
          Map<String, Object?> seen() => {...q!, 'mine': !team};
          if (p.contains('/questions')) {
            if (o.method != 'GET') sent.add((o.method, p.split('/').skip(1).join('/'), o.data));
            if (o.method == 'GET') return (200, {'payload': {'team': team, 'items': [if (q != null) seen()]}});
            final body = o.data as Map;
            if (p.endsWith('/questions')) {
              final about = body['about'] as Map;
              q = {
                '_id': 'q1', 'kind': body['kind'], 'status': 'waiting', 'unread': false, 'createdAt': '2027-01-02T08:00:00Z', 'updatedAt': '2027-01-02T08:00:00Z',
                'about': {...about, 'title': 'গোপাল সরকার', 'entryKind': 'income', 'amount': 250, 'date': '2027-01-01'},
                'messages': [{'_id': 'm1', 'side': 'asker', 'text': body['text'], 'at': '2027-01-02T08:00:00Z'}],
              };
              return (201, {'payload': seen()});
            }
            if (p.endsWith('/messages')) {
              q!['status'] = 'answered';
              q!['messages'] = [...q!['messages']! as List, {'_id': 'm2', 'side': 'team', 'text': body['text'], 'at': '2027-01-02T08:05:00Z', 'by': {'name': 'রিপন দাস', 'role': 'ম্যানেজার'}}];
            }
            return (200, {'payload': seen()});
          }
          if (p.contains('/plan')) return (200, {'payload': {'items': [], 'can': {}}});
          if (p.contains('/entries')) return (200, {'payload': {'items': ((fund[who] as Map)['payload'] as Map)['recent'], 'total': 18, 'sum': 0}});
          final data = jsonDecode(jsonEncode(fund[who])) as Map;
          (data['payload'] as Map)['questions'] = q == null ? 0 : 1;
          return (200, data);
        };
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
    }

    Future<void> start(String who, String role) async {
      ApiClient.instance.cache.clear();
      await open(t, server(who), role);
      t.view.physicalSize = const Size(700, 2400);
      await t.pump();
    }

    await start('vill', 'villagers');
    await tap(find.text('লেনদেন').first);
    await tap(find.text('গোপাল সরকার').first);
    await tap(find.text('প্রশ্ন করুন').last);
    expect(find.textContaining('আপনার নাম কেউ দেখবেন না'), findsOneWidget);
    await tap(find.text('আপত্তি আছে'));
    await type(t, 'কোথায় ভুল মনে হচ্ছে, লিখুন', 'টাকা কম লেখা হয়েছে?');
    await tap(find.text('ম্যানেজারকে পাঠান'));
    expect(sent.single.$2, 'questions');
    expect(sent.single.$3, {'kind': 'claim', 'about': {'type': 'entry', 'id': '6b37b4e43d4b19ac3aed2d0f'}, 'text': 'টাকা কম লেখা হয়েছে?'});
    expect(find.text('আপনি (নাম গোপন)'), findsOneWidget);
    await close(t);

    await start('mgr', 'rbc');
    await tap(find.textContaining('দেখে জবাব দিন'));
    await tap(find.textContaining('টাকা কম লেখা হয়েছে?'));
    expect(find.text('নাম গোপন'), findsOneWidget);
    expect(find.text('✓ উত্তর পেয়েছি, শেষ করুন'), findsNothing, reason: 'only the asker ends it');
    await type(t, 'জবাব লিখুন', 'দেখে ঠিক করছি');
    await tap(find.text('পাঠান'));
    expect(sent.last.$2, 'questions/q1/messages');
    expect(sent.last.$3, {'text': 'দেখে ঠিক করছি'});
    expect(find.text('রিপন দাস · ম্যানেজার'), findsOneWidget);
    await close(t);

    // নোটিফিকেশনে চাপলে সোজা ওই প্রশ্নটিই খোলে
    ApiClient.instance.cache.clear();
    await open(t, server('vill'), 'villagers', nativeScreen('https://rbcweb.site/fund/vill?question=q1#questions'));
    expect(find.text('আপনি (নাম গোপন)'), findsOneWidget);
    expect(find.text('দেখে ঠিক করছি'), findsWidgets);
    await close(t);
  });

  test('fund links open the native pages', () {
    expect(nativeScreen('https://rbcweb.site/fund/abc#cash'), isA<FundPage>().having((p) => p.id, 'id', 'abc').having((p) => p.tab, 'tab', 'cash'));
    expect(nativeScreen('https://evil.com/fund'), isNull);
    expect(taka(1234567.5), '৳\u00A0১২,৩৪,৫৬৭.৫');
  });
}
