import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/theme/app_theme.dart';
import 'package:rbc_flutter_professional/features/cast/cast_page.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast.dart';
import 'package:rbc_flutter_professional/features/cast/screen_cast_page.dart';
import 'package:rbc_flutter_professional/features/site/open_link.dart';

const _channel = MethodChannel('rbc/tv_cast');

void main() {
  final cast = ScreenCast.instance;
  final calls = <String>[];
  var opens = true;

  Future<void> phoneSays(WidgetTester tester, bool shown) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage('rbc/tv_cast', const StandardMethodCodec().encodeMethodCall(MethodCall('shown', shown)), (_) {});
    await tester.pump();
  }

  void mock(WidgetTester tester) {
    calls.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.arguments == null ? call.method : '${call.method}:${call.arguments}');
      return call.method == 'shown' ? false : opens;
    });
  }

  Future<void> privatePage(WidgetTester tester) => tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const TvPrivate(child: Scaffold(body: Column(children: [Text('NID ১২৩'), TextField()]))),
      ));

  testWidgets('টিভিতে দেখানো শুরু হলে গোপন পাতা ঢাকে, লেখা হারায় না, শেষ হলে খোলে', (tester) async {
    mock(tester);
    await cast.listen();
    await privatePage(tester);
    await tester.enterText(find.byType(TextField), 'অর্ধেক লেখা');

    await phoneSays(tester, true);
    expect(find.text('NID ১২৩'), findsNothing);
    expect(find.text('পর্দা এখন টিভিতে দেখানো হচ্ছে'), findsOneWidget);
    expect(find.text('এখন টিভিতে দেখাচ্ছি না'), findsNothing, reason: 'ফোন নিজে জানালে অস্বীকার করা যায় না');
    expect(calls, contains('keepOn:true'));

    await phoneSays(tester, false);
    expect(find.text('NID ১২৩'), findsOneWidget);
    expect(find.text('অর্ধেক লেখা'), findsOneWidget);
    expect(calls.last, 'keepOn:false');
  });

  testWidgets('তবুও খুললে দেখা যায়, পরের বার আবার ঢাকে', (tester) async {
    mock(tester);
    await privatePage(tester);
    await phoneSays(tester, true);
    await tester.tap(find.text('তবুও খুলুন'));
    await tester.pump();
    expect(find.text('NID ১২৩'), findsOneWidget);
    await phoneSays(tester, false);
    await phoneSays(tester, true);
    expect(find.text('NID ১২৩'), findsNothing);
    await phoneSays(tester, false);
  });

  testWidgets('ফোন না জানালেও অ্যাপ থেকে শুরু করলে ঢাকে; শেষ বললে খোলে', (tester) async {
    mock(tester);
    opens = true;
    expect(await cast.open(), isTrue);
    await privatePage(tester);
    expect(find.text('NID ১২৩'), findsNothing);
    await tester.tap(find.text('এখন টিভিতে দেখাচ্ছি না'));
    await tester.pump();
    expect(find.text('NID ১২৩'), findsOneWidget);
    expect(cast.active, isFalse);
  });

  testWidgets('টিভির সংযোগ কাটলে দেখানো শেষ', (tester) async {
    mock(tester);
    await cast.open();
    await phoneSays(tester, true);
    await phoneSays(tester, false);
    expect(cast.active, isFalse);
  });

  for (final size in [const Size(360, 740), const Size(800, 360)]) {
    testWidgets('পাতা ${size.width.toInt()} চওড়ায় আঁটে; ফোনে সুবিধা না থাকলে জানায়', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      mock(tester);
      opens = false;
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const ScreenCastPage()));
      await tester.tap(find.text('টিভি বেছে নিন'));
      await tester.pumpAndSettle();
      expect(find.textContaining('পাওয়া যায়নি'), findsOneWidget);
      expect(cast.active, isFalse);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const TvPrivate(child: SizedBox())));
      await phoneSays(tester, true);
      expect(tester.takeException(), isNull);
      // ড্যাশবোর্ডের ট্যাবের মতো ছোট জায়গায়
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [SizedBox(height: 120), Expanded(child: TvPrivate(compact: true, child: Text('ভেতর')))]),
      ));
      expect(find.text('ভেতর'), findsNothing);
      expect(tester.takeException(), isNull);
      await phoneSays(tester, false);
    });
  }

  test('দুটি আলাদা ঠিকানা, আর ওয়েবের গোপন পাতা ঢাকা', () {
    expect(nativeScreen('/cast/screen'), isA<ScreenCastPage>());
    expect(nativeScreen('/cast'), isA<CastScreen>());
    expect(screenFor('/login'), isA<TvPrivate>());
    expect(screenFor('/upcomming'), isNot(isA<TvPrivate>()));
  });
}
