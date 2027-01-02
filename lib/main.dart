import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/app.dart';
import 'package:rbc_flutter_professional/core/config/server_address.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';
import 'package:rbc_flutter_professional/core/services/app_usage.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/core/services/steady.dart';
import 'package:rbc_flutter_professional/firebase_options.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/providers/village_provider.dart';
import 'package:rbc_flutter_professional/ui/colors.dart';

Future<void> main() async {
  SteadyBinding.ensureInitialized();
  Steady.watchErrors();

  // কোনো ধাপ আটকালে বা না পারলেও অ্যাপ খোলে
  await _step('firebase', _startFirebase, seconds: 10);
  await _step('time zones', () async => tz.initializeTimeZones());
  await _step('roots', Steady.trustNewRoots);
  await _step('images', ApiCache.dropOldImages);
  await _step('theme', C.load);
  await _step('server address', ServerAddress.instance.load);
  await _step('usage', AppUsage().start);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => VillageProvider()),
        ChangeNotifierProvider.value(value: PanjikaNotify.instance),
      ],
      child: const RbcApp(),
    ),
  );

  unawaited(ServerAddress.instance.refresh());

  // অনুমতির প্রশ্ন বা ধীর নেটওয়ার্কের জন্য অ্যাপ খোলা আটকে থাকে না
  await _startNotifications();
}

Future<void> _step(String name, Future<void> Function() run, {int seconds = 4}) async {
  try {
    await run().timeout(Duration(seconds: seconds));
  } catch (e) {
    debugPrint('start, $name: $e');
  }
}

Future<void> _startFirebase() async {
  for (var left = 1; ; left--) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      return;
    } catch (e) {
      if (left == 0 || Firebase.apps.isNotEmpty) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
  }
}

Future<void> _startNotifications() async {
  for (final start in [
    RbcNotificationService.init,
    RbcFirebaseNotificationService.init,
    PanjikaNotify.instance.start,
  ]) {
    try {
      await start();
    } catch (e) {
      debugPrint('notifications: $e');
    }
  }
}
