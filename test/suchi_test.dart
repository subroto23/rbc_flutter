import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_data.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_list.dart';
import 'package:rbc_flutter_professional/features/suchi/suchi_page.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

void main() {
  final now = DateTime.parse('2027-01-01T22:30:00+06:00').toUtc();
  J row(String from, [String to = '']) => {'date': '2027-01-01', 'from': from, 'to': to};

  test('কর্মসূচির সময়: আসছে, চলছে, রাত পেরিয়ে, শেষ', () {
    expect(whenOf(row('23:00'), now)!.kind, 'soon');
    expect(whenOf(row('23:00'), now)!.left, const Duration(minutes: 30));
    // রাত ১০টা থেকে ভোর ৪টা: পরের দিনে গিয়ে শেষ
    expect(whenOf(row('22:00', '04:00'), now)!.left, const Duration(hours: 5, minutes: 30));
    expect(whenOf(row('22:00'), now)!.kind, 'live'); // শেষ না থাকলে এক ঘণ্টা
    expect(whenOf(row('20:00'), now)!.kind, 'done');
    expect(whenOf(row(''), now), isNull);
    expect(shortLeft(const Duration(days: 2, hours: 5)), '২ দিন ৫ ঘণ্টা');
    expect(shortLeft(const Duration(hours: 2, minutes: 1, seconds: 9)), '০২:০১:০৯');
  });

  test('অনুষ্ঠানের দিন গোনা ও তালিকার ক্রম', () {
    J e(String a, String b) => {'title': a, 'startDate': a, 'endDate': b};
    final s = Span(e('2026-12-31', '2027-01-02'), '2027-01-01');
    expect((s.state, s.dayNo, s.total), ('live', 2, 3));
    expect(Span(e('2027-01-05', ''), '2027-01-01').daysLeft, 4);
    final rows = sortedPlans([e('2026-11-01', ''), e('2027-02-01', ''), e('2026-12-01', ''), e('2027-01-01', ''), e('2027-01-09', '')], '2027-01-01');
    expect([for (final (x, _) in rows) x['title']], ['2027-01-01', '2027-01-09', '2027-02-01', '2026-12-01', '2026-11-01']);
  });

  test('কমিটি পদের ক্রমে', () {
    J m(String n, String p) => {'name': n, 'post': p};
    final b = boardOf([m('ক', ''), m('খ', 'কোষাধ্যক্ষ'), m('গ', 'প্রধান উপদেষ্টা'), m('ঘ', 'সভাপতি'), m('ঙ', 'প্রচার সম্পাদক')]);
    List<Object?> names(List<J> l) => [for (final x in l) x['name']];
    expect([names(b.chiefs), names(b.officers), names(b.advisers), names(b.members)], [[], ['ঘ', 'খ', 'ঙ'], ['গ'], ['ক']]);
    final two = boardOf([m('ক', 'সদস্য সচিব'), m('খ', 'আহ্বায়ক'), m('গ', 'কার্যনির্বাহী সদস্য'), m('ঘ', 'সহ-সভাপতি')]);
    expect([names(two.chiefs), names(two.officers), names(two.members)], [['খ', 'ক'], ['ঘ'], ['গ']]);
  });

  test('ঠিকানা নেটিভ পর্দায় খোলে', () {
    expect(nativeScreen('/suchi'), isA<SuchiListPage>());
    final page = nativeScreen('/suchi/abc#committee');
    expect(page, isA<SuchiPage>().having((p) => (p.id, p.part), 'id, part', ('abc', 'committee')));
  });

  testWidgets('ইন্টারনেট না থাকলে আবার চেষ্টার বোতাম আসে', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    await t.pumpWidget(const MaterialApp(home: SuchiListPage()));
    for (var i = 0; i < 10 && find.text('আবার চেষ্টা').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('আবার চেষ্টা'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
