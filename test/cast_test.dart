import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/cast/cast_link.dart';
import 'package:rbc_flutter_professional/features/cast/cast_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';

void main() {
  test('টিভিতে শুধু সবার দেখার পাতা যায়', () {
    expect(castPath('https://www.rbcweb.site/post/view/1?x=2'), '/post/view/1?x=2');
    expect(castPath('rbcweb.site'), '/');
    for (final bad in ['', 'https://evil.test/a', '//evil.test', '/dashboard/finance', '/present', '/earn-view', 'https://rbcweb.site/login']) {
      expect(() => castPath(bad), throwsA(isA<CastError>()), reason: bad);
    }
    expect(castLabel('/posts/all/page/2'), 'সংবাদ');
  });
  test('সংযোগ কখন শেষ ধরা হয়', () {
    expect(const CastError('x', status: 403).gone, isTrue);
    expect(const CastError('x').offline, isTrue);
    expect(const CastError('x', status: 500).gone, isFalse);
  });
  test('ঠিকানা নেটিভ পর্দায় খোলে', () => expect(nativeScreen('/cast?from=/weather'), isA<CastScreen>().having((s) => s.from, 'from', '/weather')));
}
