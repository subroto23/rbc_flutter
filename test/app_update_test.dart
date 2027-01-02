import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/features/update/app_update_gate.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';
import 'package:rbc_flutter_professional/features/update/app_version.dart';

const _json = {
  'versionName': '2.2.0',
  'versionCode': 3002,
  'minVersionCode': 3002,
  'files': {
    'arm64-v8a': {'url': 'https://x/64.apk', 'size': 30000000},
    'armeabi-v7a': {'url': 'https://x/32.apk', 'size': 25000000},
  },
};

class _Fake extends AppUpdateService {
  _Fake({this.update, this.result = ApkCheck.ok, this.allowed = true, this.fail = false});
  final AppRelease? update;
  final ApkCheck result;
  final bool fail;
  bool allowed;
  int installs = 0;
  int offlineChecks = 0;

  @override
  Future<AppRelease?> requiredUpdate() async => offlineChecks-- > 0 ? throw Exception('offline') : update;
  @override
  Future<String> download(AppRelease release, void Function(double) onProgress) async =>
      fail ? throw Exception('offline') : '/nowhere/a.apk';
  @override
  Future<ApkCheck> check(String path) async => result;
  @override
  Future<bool> canInstall() async => allowed;
  @override
  Future<void> openInstallSettings() async => allowed = true;
  @override
  Future<void> install(String path) async => installs++;
}

final _release = AppRelease.fromJson(_json, ['arm64-v8a', 'armeabi-v7a']);

Future<void> _pump(WidgetTester tester, _Fake service) async {
  await tester.pumpWidget(MaterialApp(
    builder: (_, child) => AppUpdateGate(service: service, child: child!),
    home: const Scaffold(body: Text('home')),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('each phone gets the file for its processor', () {
    expect(_release.url, 'https://x/64.apk');
    expect(AppRelease.fromJson(_json, ['armeabi-v7a', 'armeabi']).url, 'https://x/32.apk');
  });

  testWidgets('the installed version is shown in Bangla digits', (tester) async {
    const channel = MethodChannel('com.rbc15.rbc/update');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => {'versionName': '2.16.0', 'versionCode': 3018});
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: AppVersionText(color: Colors.black)));
    await tester.pumpAndSettle();
    expect(find.text('ভার্সন ২.১৬.০ (৩০১৮)'), findsOneWidget);
  });

  testWidgets('current app is not covered', (tester) async {
    await _pump(tester, _Fake());
    expect(find.text('home').hitTestable(), findsOneWidget);
    expect(find.text('আপডেট করুন'), findsNothing);
  });

  testWidgets('outdated app is covered and update installs', (tester) async {
    final service = _Fake(update: _release);
    await _pump(tester, service);
    expect(find.text('home').hitTestable(), findsNothing);
    await tester.tap(find.text('এখনই আপডেট করুন'));
    await tester.pumpAndSettle();
    expect(service.installs, 1);
    expect(find.text('home').hitTestable(), findsNothing);
  });

  testWidgets('asks for install permission, then continues on return', (tester) async {
    final service = _Fake(update: _release, allowed: false);
    await _pump(tester, service);
    await tester.tap(find.text('এখনই আপডেট করুন'));
    await tester.pumpAndSettle();
    expect(service.installs, 0);
    await tester.tap(find.text('অনুমতি দিন'));
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(service.installs, 1);
  });

  testWidgets('no internet at start: app opens, and the update appears once online', (tester) async {
    await _pump(tester, _Fake(update: _release)..offlineChecks = 1);
    expect(find.text('home').hitTestable(), findsOneWidget);
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    expect(find.text('আপডেট করুন'), findsOneWidget);
  });

  testWidgets('failed download offers retry and the browser', (tester) async {
    await _pump(tester, _Fake(update: _release, fail: true));
    await tester.tap(find.text('এখনই আপডেট করুন'));
    await tester.pumpAndSettle();
    expect(find.text('আবার চেষ্টা করুন'), findsOneWidget);
    expect(find.text('ব্রাউজার দিয়ে নামান'), findsOneWidget);
  });

  testWidgets('a build signed with another key never locks people out', (tester) async {
    final service = _Fake(update: _release, result: ApkCheck.otherKey);
    await _pump(tester, service);
    await tester.tap(find.text('এখনই আপডেট করুন'));
    await tester.pumpAndSettle();
    expect(service.installs, 0);
    expect(find.text('home').hitTestable(), findsOneWidget);
  });
}
