import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/present/present_page.dart';
import 'package:rbc_flutter_professional/features/present/stage.dart';
import 'package:rbc_flutter_professional/ui/export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final durga = PujaType({'key': 'durga', 'label': 'দুর্গাপূজা', 'years': [2024, 2025]});

  test('বন্ধ করা অংশ বাছা থাকলে অনুমতি আছে এমন অংশে যায়', () {
    expect(deckAllowed('finance', {'puja'}), isFalse);
    expect(deckAllowed('puja', {'pronami'}), isTrue);
    expect(deckAllowed('full', const {}), isFalse);
    final o = PresentOpts({'deck': 'finance', 'years': [1999, 2025], 'pujas': ['durga', 'নেই']})..fix({'website'}, [2025, 2024], [durga]);
    expect([o.deck, o.years, o.pujas], ['system', [2025], ['durga']]);
  });

  test('পূজার বছর না বাছলে শেষ বছর, পূর্ণ প্রতিবেদনে উপরের বছর', () {
    final o = PresentOpts({'deck': 'puja'});
    expect(o.yearsOf(durga), [2025]);
    o.deck = 'full';
    expect(o.yearsOf(durga), isEmpty);
    o.pujaYears = {'durga': [2024, 1990]};
    expect(o.yearsOf(durga), [2024]);
    expect((PresentOpts({'deck': 'compare'})..years = [2025]).tooFew, isTrue);
  });

  test('মাপকাঠি সংরক্ষণ করে আবার পড়লে একই থাকে, ভুল মান ঠিক হয়', () {
    final o = PresentOpts({'deck': 'compare', 'cat': 'rbc', 'interval': 30, 'auto': false, 'years': [2025]});
    expect(PresentOpts(jsonDecode(jsonEncode(o.toJson())) as Map<String, dynamic>).toJson(), o.toJson());
    final bad = PresentOpts({'deck': 'x', 'cat': 'y', 'interval': 900});
    expect([bad.deck, bad.cat, bad.interval, bad.auto], ['finance', 'all', 60, true]);
  });

  test('মঞ্চের খবর থেকে স্লাইডের তালিকা', () {
    final s = Stage()..hear(jsonEncode({'type': 'deck', 'imgs': <String>[], 'slides': [{'t': 'ক', 'k': 'cover', 's': 'x'}, {'t': 'খ', 'k': 'divider', 's': '২০২৬', 'c': '#d9480f', 'n': 'বলুন'}]}));
    expect([for (final x in s.slides) (x.title, x.section, x.divider)], [('ক', 'শুরু', false), ('খ', '২০২৬', true)]);
    s.go(-1);
    expect(s.index, 1);
    s.dispose();
  });

  test('PDF-এর পাতা ও সূচির জায়গা ঠিক', () {
    final pdf = latin1.decode(jpegPdf([Uint8List.fromList([1, 2]), Uint8List.fromList([3])], 1920, 1080));
    expect(pdf, contains('/Kids [3 0 R 6 0 R] /Count 2'));
    final at = int.parse(RegExp(r'startxref\n(\d+)').firstMatch(pdf)![1]!);
    expect(pdf.substring(at, at + 4), 'xref');
    final offsets = [for (final m in RegExp(r'(\d{10}) 00000 n').allMatches(pdf)) int.parse(m[1]!)];
    for (final (i, o) in offsets.indexed) {
      expect(pdf.substring(o), startsWith('${i + 1} 0 obj'));
    }
  });
}
