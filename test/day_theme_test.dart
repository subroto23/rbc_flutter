import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/home/day/day_theme.dart';

void main() {
  // বাংলাদেশ সময় = UTC + ৬
  DayTheme at(int y, int m, int d, [int hour = 11]) => DayTheme.of(DateTime.utc(y, m, d, hour).subtract(const Duration(hours: 6)));

  test('উৎসবের দিনে সেই উৎসবের দৃশ্য', () {
    expect(at(2027, 3, 10).scene, Scene.eid);
    expect(at(2027, 4, 14).scene, Scene.boishakh);
    expect(at(2027, 2, 11).scene, Scene.saraswati);
    expect(at(2027, 10, 8).scene, Scene.durga);
    expect(at(2027, 10, 28).scene, Scene.diwali);
    expect(at(2027, 12, 16).scene, Scene.flag);
    expect(at(2027, 2, 21).scene, Scene.shaheed);
    expect(at(2027, 12, 25).scene, Scene.christmas);
  });

  test('সাধারণ দিনে আকাশ চলে সূর্য ওঠা-ডোবার সাথে', () {
    final morning = at(2027, 1, 2, 8), noon = at(2027, 1, 2, 12), night = at(2027, 1, 2, 22);
    expect(morning.scene, Scene.sky);
    expect((morning.greeting, noon.greeting, night.greeting), ('শুভ সকাল', 'শুভ দুপুর', 'শুভ রাত্রি'));
    expect(morning.sunAt, inInclusiveRange(0, .3));
    expect(noon.sunAt, inInclusiveRange(.4, .6));
    expect(night.sunAt, greaterThan(1));
    expect((noon.sunrise, noon.sunset), ('৬:৪৩', '৫:২৬'));
  });

  test('সারা বছর প্রতিদিন চলে, উৎসব ছাড়া কোনো ফাঁকা লেখা নেই', () {
    for (var d = DateTime.utc(2027, 1, 1); d.year == 2027; d = d.add(const Duration(days: 1))) {
      final t = DayTheme.of(d);
      expect(t.greeting.isNotEmpty && t.date.isNotEmpty, isTrue);
      expect(t.sunAt, inInclusiveRange(0, 2));
    }
  });
}
