import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/posts/add_post_screen.dart';
import 'package:rbc_flutter_professional/features/posts/post_poll.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

/// সার্ভারের বদলি: কী পাঠানো হলো আর কী উত্তর যাবে
class _Server implements HttpClientAdapter {
  final sent = <(String, Object?)>[];
  final replies = <String, (int, Object)>{};

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    if (o.method == 'POST') sent.add((o.path, o.data));
    final (code, data) = replies['${o.method} ${o.path}'] ?? (200, <Object>[]);
    return ResponseBody.fromString(jsonEncode(data), code, headers: {
      'content-type': ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> pollPost({bool multiple = false, bool closed = false, List<int> mine = const [], List<int>? votes}) => {
      '_id': 'p1',
      'poll': <String, dynamic>{
        'question': 'এবার পিকনিক কোথায় হলে ভালো হয়?',
        'multiple': multiple,
        'endsAt': closed ? '2027-01-01T00:00:00Z' : '2027-01-05T10:00:00Z',
        'closed': closed,
        'people': votes == null ? 0 : 20,
        'open': votes != null,
        'mine': mine,
        'options': [
          for (final (i, t) in ['সোনারগাঁও', 'কক্সবাজার', 'সিলেটের চা বাগান'].indexed) {'text': t, if (votes != null) 'votes': votes[i]},
        ],
      },
    };

Map<String, dynamic> quizPost({bool open = false}) => {
      '_id': 'q1',
      'quiz': <String, dynamic>{
        'title': 'রূপসী বাংলা ক্লাব কুইজ',
        'endsAt': null,
        'closed': false,
        'people': open ? 8 : 7,
        'open': open,
        'own': false,
        'mine': open ? {'picks': [1, 0], 'score': 1} : null,
        if (open) 'average': 1.5,
        'questions': [
          {'text': 'ক্লাব কত সালে প্রতিষ্ঠিত?', 'options': [{'text': '২০১০', if (open) 'votes': 2}, {'text': '২০১৫', if (open) 'votes': 6}], if (open) 'correct': 1, if (open) 'note': 'নববর্ষের দিনে শুরু হয়েছিল।'},
          {'text': 'দুর্গাপূজা কোন ঋতুতে হয়?', 'options': [{'text': 'শীত', if (open) 'votes': 3}, {'text': 'শরৎ', if (open) 'votes': 5}], if (open) 'correct': 1, if (open) 'note': ''},
        ],
      },
    };

/// নকল সার্ভারের উত্তর আসা পর্যন্ত (তার জন্য কোনো অ্যানিমেশন চলে না)
Future<void> settle(WidgetTester t) async {
  await t.pump(const Duration(milliseconds: 100));
  await t.pump(const Duration(milliseconds: 100));
  await t.pumpAndSettle();
}

void main() {
  final server = _Server();
  setUp(() {
    server.sent.clear();
    server.replies.clear();
    ApiClient.instance.dio.httpClientAdapter = server;
    uiNow = () => DateTime.utc(2027, 1, 3, 9);
  });
  tearDown(() => uiNow = DateTime.now);

  Future<void> show(WidgetTester t, Widget page) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(360, 1500);
    addTearDown(t.view.reset);
    C.pick(false);
    final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'user');
    await t.pumpWidget(ChangeNotifierProvider.value(value: auth, child: MaterialApp(theme: AppTheme.now, home: page)));
    await t.pump();
  }

  Widget card(Map<String, dynamic> post) => Scaffold(body: SingleChildScrollView(child: PostPoll(post: post)));

  testWidgets('a plain post has neither', (t) async {
    await show(t, card({'_id': 'x', 'post': 'লেখা'}));
    expect(t.getSize(find.byType(PostPoll)).height, 0);
  });

  testWidgets('one tap votes, the result stays in the post, and the choice can be changed', (t) async {
    final post = pollPost();
    server.replies['POST /api/v1/app-posts/p1/answer'] = (200, {'poll': pollPost(mine: [1], votes: [5, 10, 5])['poll']!});
    await show(t, card(post));
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('২ দিন বাকি'), findsOneWidget);
    await t.tap(find.text('কক্সবাজার'));
    await settle(t);
    expect('${server.sent.single.$2}', '{picks: [1]}');
    expect(find.text('৫০%'), findsOneWidget);
    expect((post['poll'] as Map)['people'], 20);
    await t.tap(find.text('মত বদলান'));
    await t.pump();
    await t.tap(find.text('সোনারগাঁও'));
    await settle(t);
    expect('${server.sent.last.$2}', '{picks: [0]}');
  });

  testWidgets('several choices go together', (t) async {
    await show(t, card(pollPost(multiple: true)));
    server.replies['POST /api/v1/app-posts/p1/answer'] = (200, {'poll': pollPost(multiple: true, mine: [0, 2], votes: [20, 4, 20])['poll']!});
    await t.tap(find.text('সিলেটের চা বাগান'));
    await t.pump();
    await t.tap(find.text('সোনারগাঁও'));
    await t.pump();
    expect(server.sent, isEmpty);
    await t.tap(find.text('ভোট দিন'));
    await settle(t);
    expect('${server.sent.single.$2}', '{picks: [0, 2]}');
    expect(find.text('১০০%'), findsNWidgets(2));
  });

  testWidgets('too late: says why and shows the result', (t) async {
    server.replies['POST /api/v1/app-posts/p1/answer'] = (409, {'message': 'সময় শেষ হয়ে গেছে'});
    server.replies['GET /api/v1/app-posts/p1'] = (200, pollPost(closed: true, votes: [20, 0, 0]));
    await show(t, card(pollPost()));
    await t.tap(find.text('কক্সবাজার'));
    await settle(t);
    expect(find.text('সময় শেষ হয়ে গেছে'), findsOneWidget);
    expect(find.text('১০০%'), findsOneWidget);
    expect(find.text('মত বদলান'), findsNothing);
  });

  testWidgets('quiz: one question at a time, then score and right answers', (t) async {
    final post = quizPost();
    server.replies['POST /api/v1/app-posts/q1/answer'] = (200, {'quiz': quizPost(open: true)['quiz']!});
    await show(t, card(post));
    await t.tap(find.text('কুইজে অংশ নিন'));
    await t.pumpAndSettle();
    await t.tap(find.text('পরের প্রশ্ন'));
    await t.pump();
    expect(find.text('প্রশ্ন ১/২'), findsOneWidget, reason: 'nothing chosen yet');
    await t.tap(find.text('২০১৫'));
    await t.pump();
    await t.tap(find.text('পরের প্রশ্ন'));
    await t.pump();
    await t.tap(find.text('শীত'));
    await t.pump();
    await t.tap(find.text('উত্তর জমা দিন'));
    await settle(t);
    expect('${server.sent.single.$2}', '{picks: [1, 0]}');
    expect(find.text('আপনি ২টির মধ্যে ১টি সঠিক দিয়েছেন।'), findsOneWidget);
    expect(find.text('নববর্ষের দিনে শুরু হয়েছিল।'), findsOneWidget);
    await t.pageBack();
    await settle(t);
    expect(find.text('উত্তর ও ফল দেখুন'), findsOneWidget);
  });

  test('web addresses', () {
    expect(webAddress(' rbcweb.site/app '), 'https://rbcweb.site/app');
    expect(webAddress('http://a.com/?x=1'), 'http://a.com/?x=1');
    for (final bad in ['', 'হ্যালো', 'a b.com', 'javascript:alert(1)', 'ftp://a.com', 'https://a']) {
      expect(webAddress(bad), isNull, reason: bad);
    }
  });

  group('composer', () {
    testWidgets('a link goes on its own last line', (t) async {
      await show(t, const AddPostScreen());
      await t.enterText(find.byType(TextField).first, 'দেখুন');
      await t.tap(find.text('লিংক'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).last, 'rbcweb.site/app');
      await t.tap(find.text('যোগ করুন'));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField).first).controller!.text, 'দেখুন\nhttps://rbcweb.site/app');
    });

    Finder hint(String h) => find.byWidgetPredicate((w) => w is TextField && w.decoration?.hintText == h);
    Future<void> post(WidgetTester t) async {
      await t.ensureVisible(find.text('প্রতিজ্ঞা মেনে পোস্ট করুন'));
      await t.pumpAndSettle();
      await t.tap(find.text('প্রতিজ্ঞা মেনে পোস্ট করুন'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }

    testWidgets('a poll needs a question and two options, empty boxes are left out', (t) async {
      await show(t, const AddPostScreen());
      await t.ensureVisible(find.text('পোল'));
      await t.tap(find.text('পোল'));
      await t.pump();
      await post(t);
      expect(find.text('পোলে প্রশ্ন লিখুন'), findsOneWidget);
      await t.enterText(hint('কী জানতে চান?'), 'কবে সভা?');
      await t.enterText(hint('বিকল্প ১'), 'শুক্রবার');
      await t.tap(find.text('আরেকটি বিকল্প'));
      await t.pump();
      await t.enterText(hint('বিকল্প ৩'), 'শনিবার');
      await t.tap(find.text('৩ দিন'));
      await post(t);
      final (path, data) = server.sent.last;
      expect(path, '/api/v1/app-posts');
      expect((data as Map)['poll'], {'question': 'কবে সভা?', 'options': ['শুক্রবার', 'শনিবার'], 'multiple': false, 'days': 3});
      await t.pumpAndSettle();
    });

    testWidgets('quiz keeps the right answer when options are removed', (t) async {
      await show(t, const AddPostScreen());
      await t.tap(find.text('কুইজ'));
      await t.pump();
      await t.enterText(hint('কুইজের নাম'), 'কুইজ ১');
      await t.enterText(hint('প্রশ্নটি লিখুন'), '২+২?');
      await t.tap(find.text('আরেকটি বিকল্প'));
      await t.pump();
      await t.enterText(hint('বিকল্প ২'), '৩');
      await t.enterText(hint('বিকল্প ৩'), '৪');
      await post(t);
      expect(find.textContaining('সঠিক উত্তরটি বেছে দিন'), findsOneWidget);
      await t.tap(find.byTooltip('এটিকে সঠিক উত্তর করুন').last);
      await t.pump();
      await t.tap(find.byTooltip('বিকল্পটি বাদ দিন').first);
      await t.pump();
      await t.pump(const Duration(seconds: 5));
      await post(t);
      expect(((server.sent.last.$2 as Map)['quiz'] as Map)['questions'], [
        {'text': '২+২?', 'options': ['৩', '৪'], 'correct': 1, 'note': ''}
      ]);
      await t.pumpAndSettle();
    });

    testWidgets('going back asks before a written poll is lost', (t) async {
      await show(t, Builder(builder: (c) => TextButton(onPressed: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => const AddPostScreen())), child: const Text('খোলো'))));
      await t.tap(find.text('খোলো'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('পোল'));
      await t.tap(find.text('পোল'));
      await t.pump();
      await t.enterText(hint('কী জানতে চান?'), 'কবে সভা?');
      await t.pump();
      await t.tap(find.byIcon(Icons.arrow_back_rounded));
      await t.pumpAndSettle();
      expect(find.text('পোস্ট না করে বের হবেন?'), findsOneWidget);
      await t.tap(find.text('বের হই'));
      await t.pumpAndSettle();
      expect(find.text('খোলো'), findsOneWidget);
    });
  });
}
