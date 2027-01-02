import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/config/media.dart';
import 'package:rbc_flutter_professional/features/events/upcoming_page.dart';
import 'package:rbc_flutter_professional/features/posts/post_card.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:video_player/video_player.dart';

class _Video extends VideoPlayerController {
  _Video(super.url, this.works) : super.networkUrl();

  final bool works;
  static final closed = <String>[];

  @override
  Future<void> initialize() async => works ? null : throw Exception('offline');

  @override
  Future<void> dispose() async => closed.add(dataSource);
}

void main() {
  test('ওয়েবের প্রতিটি পাতা অ্যাপের নিজের পর্দায় খোলে', () {
    for (final path in const [
      '/', '/earn-view', '/spend-view', '/pujacada', '/pujacada/6b37b2e83d4b19ac3aed2000', '/ajker-bangla-tarikh', '/cast', '/dashboard', '/dashboard/members', '/fund', '/fund/x', //
      '/login', '/signup', '/reset-password', '/post/view/x', '/posts/all', '/posts/all/page/2', '/present', '/pujacalculation', '/pujacalculation/details/x', '/suchi', '/suchi/x', '/system', '/tv', //
      '/upcomming', '/videos', '/videos/system-tour', '/weather', '/panjika',
    ]) {
      expect(nativeScreen(path), isNotNull, reason: path);
      expect(nativeScreen('https://rbcweb.site$path'), isNotNull, reason: path);
    }
    expect(nativeScreen('https://example.com/fund'), isNull);
  });

  test('ওয়েবসাইট না থাকলে ভিডিও অন্য জায়গা থেকে চলে', () async {
    final v = await Media.video('/videos/system-tour.mp4', open: (u) => _Video(u, u.host != 'rbcweb.site'));
    expect(v.dataSource, endsWith('/media/system-tour.mp4'));
    expect(_Video.closed, ['https://rbcweb.site/videos/system-tour.mp4']);
    await expectLater(Media.video('/videos/x.mp4', open: (u) => _Video(u, false)), throwsException);
  });

  test('ছোট কিন্তু অনেক লাইনের পোস্ট ও যুক্তাক্ষর ঠিকমতো ভাঁজ হয়', () {
    expect(shortPost('ক\nখ\nগ\nঘ\nঙ\nচ'), 'ক\nখ\nগ\nঘ\nঙ');
    expect(shortPost('ক্ষ্ম' * 300).characters.length, 220);
    expect('ক্ষ্ম' * 300, startsWith(shortPost('ক্ষ্ম' * 300)));
  });

  test('সামনের এক বছরের পূজা-পার্বণ তারিখ ধরে সাজানো', () {
    final list = festivalsFrom(DateTime(2027, 4, 10));
    expect(list.any((f) => f.event.name.contains('দুর্গাপূজা')), isTrue);
    expect(list.first.after, lessThan(15));
    for (var i = 1; i < list.length; i++) {
      expect(list[i].after, inInclusiveRange(list[i - 1].after, 364));
    }
  });
}
