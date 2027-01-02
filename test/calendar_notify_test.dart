import 'dart:async';

import 'package:device_calendar/device_calendar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/calendar_service.dart';
import 'package:rbc_flutter_professional/core/services/notification_service.dart';
import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';
import 'package:rbc_flutter_professional/features/services/notify_help_screen.dart';
import 'package:timezone/data/latest.dart' as tz;

Calendar cal(String id, String type, {bool main = false, bool readOnly = false, String name = 'x'}) =>
    Calendar(id: id, name: name, accountType: type, accountName: 'me@gmail.com', isDefault: main, isReadOnly: readOnly);

class FakeApi extends ApiClient {
  FakeApi(this.failures) : super(Dio());
  int failures;
  final sent = <Object?>[], paths = <String>[];
  @override
  Future<Response<dynamic>> post(String path, {Object? data, String? token, Options? options}) async {
    if (failures-- > 0) throw DioException(requestOptions: RequestOptions(path: path));
    sent.add(data);
    paths.add(path);
    return Response(requestOptions: RequestOptions(path: path), statusCode: 201);
  }
}

void main() {
  setUpAll(tz.initializeTimeZones);

  group('calendar choice', () {
    test('the main Google calendar wins over a local one listed first', () {
      final all = [cal('1', 'LOCAL', main: true), cal('2', 'com.google', name: 'পরিবার'), cal('3', 'com.google', main: true)];
      expect(CalendarService.pickCalendar(all)?.id, '3');
    });
    test('read-only holidays are never chosen', () {
      expect(CalendarService.pickCalendar([cal('1', 'com.google', readOnly: true), cal('2', 'com.google')])?.id, '2');
    });
    test('only a phone-local calendar: none, so the calendar app opens', () {
      expect(CalendarService.pickCalendar([cal('1', 'LOCAL', main: true), cal('2', 'com.xiaomi.local', main: true)]), isNull);
    });
  });

  group('event times', () {
    test('an all-day festival stays on its day', () {
      final (start, end) = CalendarService.span(CalendarEntry(title: 'পূজা', date: DateTime(2027, 1, 31), allDay: true));
      expect(start.millisecondsSinceEpoch, DateTime.utc(2027, 1, 31).millisecondsSinceEpoch);
      expect(end.millisecondsSinceEpoch, DateTime.utc(2027, 2, 1).millisecondsSinceEpoch);
      expect(CalendarService.localTime(start, allDay: true), DateTime(2027, 1, 31));
    });
    test('a timed event reads back at the same time', () {
      final at = DateTime(2027, 1, 5, 20, 30);
      expect(CalendarService.localTime(CalendarService.span(CalendarEntry(title: 'সভা', date: at)).$1), at);
    });
    test('Google page gets the day and the name', () {
      final url = CalendarService.googleUrl(CalendarEntry(title: 'সরস্বতী পূজা', date: DateTime(2027, 12, 31), allDay: true));
      expect(url.queryParameters['dates'], '20271231/20280101');
      expect(url.queryParameters['text'], 'সরস্বতী পূজা');
    });
  });

  test('without permission the calendar app opens, and without that app the Google page', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final entry = CalendarEntry(title: 'পূজা', date: DateTime(2027, 2, 1), allDay: true);
    Uri? opened;
    Future<CalendarAdd> add({required bool app, required bool web}) => CalendarService(
          openApp: (_) async => app ? true : throw Exception('no app'),
          openUrl: (u) async {
            opened = u;
            return web;
          },
        ).add(entry);
    expect(await add(app: true, web: true), CalendarAdd.opened);
    expect(opened, isNull);
    expect(await add(app: false, web: true), CalendarAdd.opened);
    expect(opened?.host, 'calendar.google.com');
    expect(await add(app: false, web: false), CalendarAdd.failed);
  });

  test('reminder falls back when the day before has passed', () {
    DateTime? at(DateTime now, {bool allDay = true}) =>
        RbcNotificationService.reminderTime(allDay ? DateTime(2027, 1, 10) : DateTime(2027, 1, 10, 18), allDay: allDay, now: now)?.at;
    expect(at(DateTime(2027, 1, 5)), DateTime(2027, 1, 9, 9));
    expect(at(DateTime(2027, 1, 9, 12)), DateTime(2027, 1, 10, 7));
    expect(at(DateTime(2027, 1, 10, 12)), isNull);
    expect(at(DateTime(2027, 1, 10, 12), allDay: false), DateTime(2027, 1, 10, 17));
  });

  test('phone registration is retried, and a new token is sent too', () async {
    final api = FakeApi(2), tokens = StreamController<String>();
    final service = NotificationService(getToken: () async => 't1', newTokens: tokens.stream, api: api, retryAfter: List.filled(3, Duration.zero));
    final user = AppUser.fromJson({'email': 'a@b.c', 'name': 'ক'});
    await service.registerDevice(user);
    expect(api.sent, hasLength(1));
    await service.registerDevice(user);
    expect(api.sent, hasLength(1));
    tokens.add('t2');
    await pumpEventQueue();
    expect((api.sent.last as Map)['token'], 't2');
    await tokens.close();
  });

  test('after logout the phone is released once, offline or not, and the next person gets their own', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    final api = FakeApi(0), service = NotificationService(getToken: () async => 't1', newTokens: const Stream.empty(), api: api, retryAfter: const []);
    await service.releaseDevice();
    expect(api.sent, isEmpty, reason: 'never registered');
    await service.registerDevice(AppUser.fromJson({'email': 'a@b.c', 'name': 'ক'}));
    api.failures = 1;
    await service.releaseDevice();
    expect(api.paths, ['/api/v1/notification']);
    // নেট ফিরলে, অ্যাপ আবার খোলায়; সাথে সাথে আরেকজন লগইন করলেও ক্রম ঠিক থাকে
    final released = service.releaseDevice();
    await service.registerDevice(AppUser.fromJson({'email': 'b@b.c', 'name': 'খ'}));
    await released;
    expect(api.paths.skip(1), ['/api/v1/notification/release', '/api/v1/notification']);
    expect((api.sent.last! as Map)['email'], 'b@b.c');
    await service.releaseDevice();
    await service.releaseDevice();
    expect(api.paths.where((p) => p.endsWith('/release')), hasLength(2));
  });

  testWidgets('help screen fits a small phone', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 560)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => call.method == 'canScheduleExactNotifications');
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: NotifyHelpScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // অনুমতি বন্ধ, তাই বোতাম আছে; ঠিক সময়েরটি চালু, তাই বোতাম নেই
    expect(find.text('অনুমতি দিন'), findsOneWidget);
    expect(find.text('চালু করুন'), findsNothing);
  });
}
