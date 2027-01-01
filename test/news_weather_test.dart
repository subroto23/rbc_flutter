import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/news/news_data.dart';
import 'package:rbc_flutter_professional/features/news/news_list.dart';
import 'package:rbc_flutter_professional/features/news/news_page.dart';
import 'package:rbc_flutter_professional/features/news/rich_html.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/features/videos/video_data.dart';
import 'package:rbc_flutter_professional/features/videos/videos_page.dart';
import 'package:rbc_flutter_professional/features/weather/weather_data.dart';
import 'package:rbc_flutter_professional/features/weather/weather_page.dart';
import 'package:rbc_flutter_professional/ui/format.dart';

/// ঢাকায় দুপুর ১২:১৫-এর একটি উত্তর
J sample() => {
      'current': {'time': '2027-01-01T12:15', 'temperature_2m': 24.4, 'relative_humidity_2m': 50, 'apparent_temperature': 23.6, 'is_day': 1, 'weather_code': 2, 'wind_speed_10m': 7.2},
      'hourly': {
        'time': [for (var d = 1; d < 3; d++) for (var h = 0; h < 24; h++) '2027-01-0${d}T${'$h'.padLeft(2, '0')}:00'],
        'temperature_2m': [for (var i = 0; i < 48; i++) 15 + i % 12],
        'weather_code': [for (var i = 0; i < 48; i++) const [0, 2, 3, 45, 61, 95][i % 6]],
        'precipitation_probability': [for (var i = 0; i < 48; i++) i % 3 == 0 ? 40 : 5],
        'is_day': [for (var i = 0; i < 48; i++) i % 24 > 6 && i % 24 < 18 ? 1 : 0],
      },
      'daily': {
        'time': [for (var d = 1; d < 8; d++) '2027-01-0$d'],
        'weather_code': [2, 0, 3, 61, 95, 45, 1],
        'temperature_2m_max': [25, 26, 24, 22, 23, 25, 27],
        'temperature_2m_min': [11, 12, 13, 12, 11, 10, 12],
        'precipitation_probability_max': [0, 0, 20, 70, 80, 0, 0],
        'sunrise': [for (var d = 1; d < 8; d++) '2027-01-0${d}T06:41'],
        'sunset': [for (var d = 1; d < 8; d++) '2027-01-0${d}T17:22'],
        'uv_index_max': [5, 5, 5, 5, 5, 5, 5],
      },
    };

void main() {
  test('সংবাদের লেখা, তারিখ ও পাতার নম্বর', () {
    expect(plainText('<p>পূজা &amp; মেলা</p><script>x()</script>', 50), 'পূজা & মেলা');
    expect(newsDate({'date': '2026-10-12T20:00:00Z'}), '১৩ অক্টোবর ২০২৬'); // ঢাকার তারিখ
    expect(pagerList(6, 20), [1, 0, 5, 6, 7, 0, 20]);
    expect(pagerList(3, 5), [1, 2, 3, 4, 5]);
  });

  testWidgets('সংবাদের সাজানো লেখায় স্ক্রিপ্ট ও ফর্ম আসে না', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: RichHtml('<h2>শিরোনাম</h2><p>কথা <a href="javascript:alert(1)">লিংক</a></p><script>alert(1)</script><form>ফর্ম</form><iframe src="http://x.test"></iframe>')))));
    await t.pump();
    expect(find.textContaining('শিরোনাম', findRichText: true), findsOneWidget);
    expect(find.textContaining('alert', findRichText: true), findsNothing);
    expect(find.textContaining('ফর্ম', findRichText: true), findsNothing);
  });

  test('আবহাওয়ার উত্তর পড়া', () {
    final w = Weather.parse(sample())!;
    expect((w.hours.length, w.hours.first.hour, w.days.length, w.days.first.sunrise), (12, 13, 7, '06:41'));
    expect(describe(w.code).$1, 'আংশিক মেঘলা');
    expect(weatherTip(w), contains('গরম কাপড়'));
    expect(Weather.parse({'error': true}), isNull);
    expect(placeOf({'lat': 200, 'lon': 1}), isNull);
  });

  testWidgets('আবহাওয়ার পাতা ছোট ফোনেও ধরে', (t) async {
    t.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 2400);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: WeatherBody(Weather.parse(sample())!)))));
    expect(find.text('২৪°'), findsWidgets);
    expect(find.text('আগামী ১২ ঘণ্টা'), findsOneWidget);
  });

  test('ঠিকানা নেটিভ পর্দায় খোলে', () {
    expect(nativeScreen('/posts/all'), isA<NewsListScreen>());
    expect(nativeScreen('/posts/all/page/3'), isA<NewsListScreen>().having((s) => s.page, 'page', 3));
    expect(nativeScreen('/post/view/abc'), isA<NewsScreen>().having((s) => s.id, 'id', 'abc'));
    expect(nativeScreen('/videos/${videos.last.slug}?t=12'), isA<VideoScreen>().having((s) => (s.video.slug, s.at), 'video', (videos.last.slug, 12)));
    expect(nativeScreen('/videos'), isA<VideosScreen>());
    expect(nativeScreen('/weather'), isA<WeatherScreen>());
    expect(videoClock(499), '৮:১৯');
  });
}
