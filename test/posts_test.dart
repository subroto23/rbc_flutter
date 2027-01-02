import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/posts/comments_sheet.dart';
import 'package:rbc_flutter_professional/features/posts/link_card.dart';
import 'package:rbc_flutter_professional/features/posts/post_card.dart';
import 'package:rbc_flutter_professional/features/posts/post_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';
import 'package:rbc_flutter_professional/shared/widgets/app_network_image.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';
import 'package:rbc_flutter_professional/ui/format.dart';
import 'package:rbc_flutter_professional/ui/photo.dart';

import 'auth_test.dart' show FakeIdentity, MemoryStorage;

/// SHOTS=ফোল্ডার দিলে পর্দাগুলোর ছবিও রাখে
final shots = Platform.environment['SHOTS'];

Map<String, dynamic> sample({String image = '', String text = 'কালী পূজার ছবি', List? comments}) => {
      '_id': '6a05f13b2841edfc27de0405',
      'post': text,
      'image': image,
      'creatorName': 'সুব্রত দাস',
      'creatorImage': '',
      'date': '2027-01-02T10:00:00Z',
      'likes': ['member-1', 'member-2'],
      'comments': comments ?? [],
    };

void main() {
  late Map<String, ImageProvider> pictures;

  Future<ImageProvider> paint(WidgetTester t, int w, int h) async => (await t.runAsync(() async {
        final r = ui.PictureRecorder(), c = Canvas(r);
        final size = Size(w.toDouble(), h.toDouble());
        c.drawRect(Offset.zero & size, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(size.width, size.height), [const Color(0xFF3F6B4F), const Color(0xFFD9B36C)]));
        c.drawRect(Offset.zero & size, Paint()..style = PaintingStyle.stroke..strokeWidth = w * .03..color = const Color(0xFFB91C1C));
        final img = await r.endRecording().toImage(w, h);
        return MemoryImage((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      }))!;

  setUpAll(() async {
    for (final (family, file) in const [('Inter', 'Inter-400.ttf'), ('Inter', 'Inter-600.ttf'), ('Kalpurush', 'Kalpurush.ttf')]) {
      await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file'))).load();
    }
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  });

  setUp(() {
    uiNow = () => DateTime.utc(2027, 1, 2, 13);
    pictures = {};
    Photos.fake = (u) => pictures[u] ?? MemoryImage(Uint8List(0));
    LinkInfo.fake = (u) async => u.contains('youtu')
        ? const LinkInfo(title: 'কাদিরদী কালী পূজা ২০২৬, সম্পূর্ণ অনুষ্ঠান', image: 'https://x.com/wide.png', tube: true)
        : u.contains('none')
            ? const LinkInfo()
            : const LinkInfo(title: 'বাংলা পঞ্জিকা: তিথি, পূজা ও শুভ দিন', image: 'https://x.com/wide.png');
    C.pick(false);
  });
  tearDown(() {
    uiNow = DateTime.now;
    Photos.fake = null;
    LinkInfo.fake = null;
    C.pick(false);
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  final root = GlobalKey();
  Future<void> shot(WidgetTester t, String name) async {
    if (shots == null) return;
    await t.runAsync(() async {
      final img = await (root.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
      File('$shots/$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
  }

  Future<void> show(WidgetTester t, Widget child, {String role = 'user', Size size = const Size(390, 844)}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.reset);
    final auth = AuthController(identity: FakeIdentity(), storage: MemoryStorage(), api: ApiClient(), register: (_) async {})
      ..user = AppUser(email: 'a@b.c', name: 'রতন', photo: '', token: 't', role: role);
    await t.pumpWidget(RepaintBoundary(
      key: root,
      child: ChangeNotifierProvider.value(
        value: auth,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: AppTheme.now, home: Scaffold(body: SafeArea(child: child))),
      ),
    ));
    await settle(t);
  }

  test('লেখার ভেতরের লিংক', () {
    expect(firstLink('আপডেট করুন।\napp: htttps://rbcweb.site/app'), 'https://rbcweb.site/app'); // আসল পোস্টের বানান ভুল
    expect(firstLink('দেখুন www.example.com/a।'), 'https://www.example.com/a');
    expect(firstLink('(https://bn.wikipedia.org/wiki/A_(B))'), 'https://bn.wikipedia.org/wiki/A_(B)');
    expect(firstLink('কোনো লিংক নেই. ৫.৩০ টায়'), isNull);
    expect(cleanLink('https://rbcweb.site@evil.example/'), isNull);
    expect(withoutCardLink('পূজার ভিডিও\n\nhttps://youtu.be/abcdefghijk'), 'পূজার ভিডিও');
    expect(withoutCardLink('https://youtu.be/abcdefghijk'), '');
    expect(withoutCardLink('ভিডিও: https://youtu.be/abcdefghijk'), 'ভিডিও: https://youtu.be/abcdefghijk');
  });

  test('লিংকের পরিচয় শুধু খোলা ইন্টারনেট থেকে', () {
    for (final bad in ['http://example.com', 'https://192.168.0.1/x', 'https://localhost/', 'https://router.local/', 'https://[::1]/', 'https://a.com:8443/']) {
      expect(LinkInfo.open(Uri.parse(bad)), isFalse, reason: bad);
    }
    expect(LinkInfo.open(Uri.parse('https://rbcweb.site/app')), isTrue);
    final at = Uri.parse('https://a.com/x/');
    final v = LinkInfo.parse('<head><title>t</title><meta property="og:title" content=" ক &amp; খ "><meta property="og:image" content="/i.png"></head>', at);
    expect((v.title, v.image), ('ক & খ', 'https://a.com/i.png'));
    expect(LinkInfo.parse('<title>Log in to Facebook</title>', at).title, '');
    expect(LinkInfo.parse('<meta property="og:image" content="https://192.168.0.1/i.png">', at).image, '');
    expect(LinkInfo.tubeId(Uri.parse('https://m.youtube.com/shorts/abcdefghijk?x=1')), 'abcdefghijk');
  });

  test('সময়, ছবির মাপ, শেয়ারের ঠিকানা', () {
    expect(ago('2027-01-02T12:55:00Z'), '৫ মিনিট আগে');
    expect(ago('2027-01-02T10:00:00Z'), '৩ ঘণ্টা আগে');
    expect(ago('2027-01-01T13:00:00Z'), startsWith('গতকাল'));
    expect(ago('2026-05-14T15:58:51Z'), '১৪ মে, ২০২৬');
    expect(bigPhoto('https://lh3.googleusercontent.com/a/X=s96-c'), 'https://lh3.googleusercontent.com/a/X=s800');
    expect(nativeScreen('https://rbcweb.site/post/6a05f13b2841edfc27de0405?comments=1'), isA<PostScreen>().having((p) => p.comments, 'comments', true));
    expect(nativeScreen('/post/view/6a05f13b2841edfc27de0405'), isNot(isA<PostScreen>()));
    expect(ApiCache.lifeOf('/api/v1/app-posts/6a05f13b2841edfc27de0405'), isNull);
    expect(ApiCache.lifeOf('/api/v1/app-posts'), isNotNull);
  });

  testWidgets('ছবি কাটে না, চাপ দিলে বড় হয়, নিচে টানলে বন্ধ', (t) async {
    for (final (name, w, h, tall) in [('wide', 1200, 500, 390 * 500 / 1200), ('tall', 400, 1400, 390 * 1.25)]) {
      pictures['https://x.com/$name.png'] = await paint(t, w, h);
      await show(t, ListView(children: [WholePhoto('https://x.com/$name.png')]));
      expect(t.getSize(find.byType(WholePhoto)).height, closeTo(tall, 1));
      expect(t.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
    }
    await t.tap(find.byType(WholePhoto));
    await settle(t);
    expect(find.byType(PhotoViewer), findsOneWidget);
    await shot(t, 'viewer');
    final at = t.getCenter(find.byType(PhotoViewer));
    await t.tapAt(at);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(at);
    await settle(t);
    final zoom = t.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!;
    expect(zoom.value.getMaxScaleOnAxis(), closeTo(2.5, .01));
    await t.drag(find.byType(PhotoViewer), const Offset(0, 300)); // বড় অবস্থায় টানলে ছবি সরে, বন্ধ হয় না
    await settle(t);
    expect(find.byType(PhotoViewer), findsOneWidget);
    await t.tapAt(at);
    await t.pump(const Duration(milliseconds: 60));
    await t.tapAt(at);
    await settle(t);
    expect(zoom.value.getMaxScaleOnAxis(), closeTo(1, .01));
    await t.drag(find.byType(PhotoViewer), const Offset(0, 300));
    await settle(t);
    expect(find.byType(PhotoViewer), findsNothing);
  });

  testWidgets('দুই আঙুলে টেনে বড় করা যায়', (t) async {
    pictures['https://x.com/wide.png'] = await paint(t, 1200, 800);
    await show(t, const SizedBox.expand(child: PhotoViewer(['https://x.com/wide.png', 'https://x.com/wide.png'])));
    final a = await t.startGesture(const Offset(170, 400)), b = await t.startGesture(const Offset(220, 400));
    await t.pump();
    for (var i = 0; i < 8; i++) {
      await a.moveBy(const Offset(-12, 0));
      await b.moveBy(const Offset(12, 0));
      await t.pump();
    }
    await a.up();
    await b.up();
    await settle(t);
    expect(t.widget<InteractiveViewer>(find.byType(InteractiveViewer).first).transformationController!.value.getMaxScaleOnAxis(), greaterThan(1.5));
  });

  testWidgets('কঙ্কাল শুধু ছবি আসা পর্যন্ত', (t) async {
    final pic = await paint(t, 1000, 700);
    pictures['https://x.com/a.png'] = pic;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 400);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: RepaintBoundary(key: root, child: ListView(children: const [WholePhoto('https://x.com/a.png')]))));
    expect(find.byType(PhotoSkeleton), findsOneWidget);
    await t.pump(const Duration(milliseconds: 600));
    await shot(t, 'skeleton');
    await settle(t);
    expect(find.byType(PhotoSkeleton), findsNothing);
  });

  testWidgets('ছবি না এলে ডিফল্ট ছবি, চাপ দিলে আবার চেষ্টা', (t) async {
    await show(t, ListView(children: const [WholePhoto('https://x.com/gone.png')]));
    expect(find.byType(DefaultPhoto), findsOneWidget);
    await shot(t, 'default');
    Photos.fake = (u) => pictures['ok']!;
    pictures['ok'] = await paint(t, 900, 600);
    await t.tap(find.byType(WholePhoto));
    await settle(t);
    expect(find.byType(DefaultPhoto), findsNothing);
    expect(find.byType(PhotoViewer), findsNothing);
  });

  testWidgets('পোস্ট: ছবি, লিংক, লাইক, কমেন্ট, শেয়ার', (t) async {
    pictures['https://x.com/wide.png'] = await paint(t, 1200, 640);
    pictures['https://x.com/p.png'] = await paint(t, 1000, 750);
    final comments = [
      {'id': '1', 'comments': 'খুব সুন্দর আয়োজন হয়েছে।\\nসবাইকে ধন্যবাদ', 'name': 'সিমান্ত সরকার', 'photo': '', 'date': '2027-01-02T12:50:00Z'},
      {'id': '2', 'comments': 'ভিডিও এখানে https://youtu.be/abcdefghijk', 'name': 'রতন', 'photo': '', 'email': 'a@b.c', 'date': '2027-01-02T11:00:00Z'},
      {'comments': 'জয় মা কালী', 'name': 'Tonmoy', 'photo': ''},
    ];
    Widget list() => ListView(padding: const EdgeInsets.all(12), children: [
          PostCard(post: sample(image: 'https://x.com/p.png', text: 'কালী পূজা ২০২৬ সুষ্ঠু ও সুন্দরভাবে সম্পন্ন হয়েছে। পঞ্জিকা দেখুন:\\nhttps://rbcweb.site/panjika', comments: comments)),
          PostCard(post: sample(text: 'পূজার ভিডিও\\nhttps://youtu.be/abcdefghijk')),
          PostCard(post: sample(text: 'কোন দিন বনভোজন হবে?')..['poll'] = {'question': 'কোন দিন সুবিধা?', 'options': [{'text': 'শুক্রবার', 'votes': 3}, {'text': 'শনিবার', 'votes': 1}], 'total': 4, 'mine': null}),
          PostCard(post: sample(text: 'https://none.example.com/a')..['likes'] = [], canDelete: true),
        ]);
    for (final night in [false, true]) {
      C.pick(night);
      await show(t, list(), size: const Size(390, 1600));
      await shot(t, night ? 'posts-dark' : 'posts');
    }
    C.pick(false);
    await show(t, list(), size: const Size(390, 844));
    expect(t.takeException(), isNull);
    expect(find.text('৩টি কমেন্ট'), findsOneWidget);
    await t.tap(find.text('৩টি কমেন্ট'));
    await settle(t);
    expect(find.byType(CommentRow), findsNWidgets(3));
    expect(find.text('মুছুন'), findsOneWidget); // শুধু নিজেরটি
    await shot(t, 'comments');
  });

  testWidgets('সরু ফোনে বড় লেখায়ও ধরে', (t) async {
    pictures['https://x.com/wide.png'] = await paint(t, 1200, 640);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await show(t, ListView(children: [PostCard(post: sample(text: 'https://rbcweb.site/panjika', comments: [{'comments': 'ক', 'name': 'খুব লম্বা একটি নামের মানুষ যার নাম ধরে না', 'date': '2026-01-02T11:00:00Z'}]), canDelete: true)]), size: const Size(320, 640));
    expect(t.takeException(), isNull);
    await t.tap(find.text('কমেন্ট'));
    await settle(t);
    expect(t.takeException(), isNull);
  });
}
