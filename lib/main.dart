import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:rbc_flutter_professional/app.dart';
import 'package:rbc_flutter_professional/core/config/server_address.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';
import 'package:rbc_flutter_professional/core/services/panjika_notify.dart';
import 'package:rbc_flutter_professional/core/services/rbc_firebase_notification_service.dart';
import 'package:rbc_flutter_professional/core/services/rbc_notification_service.dart';
import 'package:rbc_flutter_professional/firebase_options.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:provider/provider.dart';
import 'package:rbc_flutter_professional/providers/village_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('❌ Firebase init error: $e');
  }

  tz.initializeTimeZones();
  await ApiCache.dropOldImages();
  await ServerAddress.instance.load();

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
