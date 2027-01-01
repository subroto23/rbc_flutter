import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/features/panjika/feed.dart';
import 'package:rbc_flutter_professional/features/panjika/kit.dart';
import 'package:rbc_flutter_professional/features/panjika/panjika_page.dart';
import 'package:rbc_flutter_professional/ui/export.dart';

Almanac almanac() => Almanac(now: () => DateTime.utc(2027, 1, 1, 6));

/// fixtures/panjika.json: ওয়েবসাইটের পঞ্জিকা থেকে নেওয়া তালিকা ও দিনের বিবরণ।
List<String> lines(Almanac a) {
  String kv(Kv r) => '${r.k}${r.kSub.isEmpty ? '' : '~${r.kSub}'}=${r.v}${r.sub.isEmpty ? '' : '~${r.sub}'}';
  final out = <String>[];
  for (final k in ['puja', 'ekadashi', 'moon', 'marriage', 'grahan']) {
    for (final (_, items) in a.feedYear(k, 1433)) {
      for (final i in items) {
        out.add([k, i.kind, i.title, i.meta, i.extra].join('|'));
      }
    }
  }
  for (var i = 0; i < 365; i += 45) {
    final r = (by: 1433, i: i), x = a.day(r);
    out.add('${a.b(x, r.by)}, ${weekDays[x.wd]}|${[...a.highlights(r), ...a.detail(r), ...a.grahas(r)].map(kv).join(';')}');
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => (FontLoader('Kalpurush')..addFont(rootBundle.load('assets/fonts/Kalpurush.ttf'))).load());
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<void> open(WidgetTester t, String tab, Future<void> Function() body) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final a = almanac();
    await t.pumpWidget(MaterialApp(home: PanjikaPage(tab: tab, almanac: a)));
    await t.pumpAndSettle();
    await body();
    await t.pumpWidget(const SizedBox());
    a.dispose(); // এর ঘড়ি পরীক্ষার ভেতরেই থামাতে হয়
  }

  test('তালিকা ও দিনের বিবরণ ওয়েবের সাথে মেলে', () {
    final file = File('test/fixtures/panjika.json'), a = almanac();
    expect(lines(a), (jsonDecode(file.readAsStringSync()) as List).cast<String>());
    a.dispose();
  });

  test('প্রতিদিনের খবর: সকালে আজকের, রাতে আগামীকালের', () {
    final a = almanac(), news = panjikaNews(a, 3, now: DateTime.utc(2027, 1, 1, 6));
    // ঢাকায় তখন দুপুর ১২টা, তাই আজকের সকালেরটি পার হয়ে গেছে
    expect(news.length, 5);
    expect(news.first.at, DateTime.utc(2027, 1, 1, 14));
    expect(news.first.morning, isFalse);
    expect(news[1].at, DateTime.utc(2027, 1, 2, 0, 30));
    expect(news[2].title, 'আগামীকাল সফলা একাদশী');
    a.dispose();
  });

  for (final tab in [
    'home',
    'cal',
    'puja',
    'ekadashi',
    'moon',
    'marriage',
    'vrat',
    'shubh',
    'rashi',
    'panch',
    'day',
    'settings',
    'download',
    'tools',
    'jotok',
    'age',
    'grahan',
    'divas',
    'months',
    'নেই'
  ]) {
    testWidgets('পাতা খোলে: $tab', (t) async {
      await open(t, tab, () async {
        expect(t.takeException(), isNull);
        final list = find.byType(Scrollable).evaluate().isNotEmpty;
        if (list) {
          await t.dragFrom(const Offset(180, 560), const Offset(0, -400));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      });
    });
  }

  testWidgets('তালিকা দুই দিকেই বছর পেরিয়ে যায়', (t) async {
    await open(t, 'ekadashi', () async {
      final at = find.byType(Feed);
      int year() => [
            for (final e in find.byType(MonthBlock).evaluate()) int.parse((e.widget as MonthBlock).title.split(' ').last.split('').map((c) => '০১২৩৪৫৬৭৮৯'.indexOf(c)).join()),
          ].first;
      expect(year(), 1433);
      for (var i = 0; i < 12; i++) {
        await t.fling(at, const Offset(0, -500), 6000);
        await t.pumpAndSettle();
      }
      expect(year(), greaterThan(1433));
      for (var i = 0; i < 30; i++) {
        await t.fling(at, const Offset(0, 500), 6000);
        await t.pumpAndSettle();
      }
      expect(year(), lessThan(1433));
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('লম্বা পঞ্জিকার PDF ও ছবি', (t) async {
    await open(t, 'download', () async {
      final shot = find.byType(Shot, skipOffstage: false).evaluate().single;
      final key = shot.widget.key! as GlobalKey;
      late Uint8List pdf, png;
      await t.runAsync(() async {
        pdf = await shotPdf(key, PageSize.receiptA4);
        png = await shotPng(key);
      });
      final text = latin1.decode(pdf);
      expect(text.startsWith('%PDF-'), isTrue);
      expect(text.trimRight().endsWith('%%EOF'), isTrue);
      expect('/Type /Page '.allMatches(text).length, 1);
      expect(ByteData.sublistView(png, 16, 20).getUint32(0), 1240);
      if (Platform.environment['OUT'] case final String out) {
        File('$out.pdf').writeAsBytesSync(pdf);
        File('$out.png').writeAsBytesSync(png);
      }
    });
  });
}
