import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';

/// লগইন করা সদস্যের ফোনটি ক্লাবের নোটিফিকেশনের জন্য সার্ভারে নিবন্ধন করে।
class NotificationService {
  NotificationService({Future<String?> Function()? getToken, Stream<String>? newTokens, ApiClient? api, this.retryAfter = const [Duration(seconds: 5), Duration(seconds: 30), Duration(minutes: 2)]})
      : _getToken = getToken ?? (() => FirebaseMessaging.instance.getToken()),
        _newTokens = newTokens,
        _api = api ?? ApiClient.instance;

  static final NotificationService instance = NotificationService();

  final Future<String?> Function() _getToken;
  final Stream<String>? _newTokens;
  final ApiClient _api;
  final List<Duration> retryAfter;

  /// এই ফোনের যে টোকেন কারো নামে নিবন্ধিত
  static const _bound = 'pushToken', _storage = FlutterSecureStorage();
  Future<void>? _releasing;

  AppUser? _user;
  String? _saved;
  StreamSubscription<String>? _refresh;

  /// অনুমতি না থাকলেও নিবন্ধন হয়: পরে ফোনের সেটিংসে চালু করলে সাথে সাথে খবর আসে।
  /// নেটওয়ার্ক বা সার্ভার তখন না পেলে কিছুক্ষণ পর পর আবার চেষ্টা হয়।
  Future<void> registerDevice(AppUser user) async {
    await _releasing; // আগে শেষ না হলে নতুন জনের নিবন্ধনই বাতিল হতো
    _user = user;
    _refresh ??= (_newTokens ?? FirebaseMessaging.instance.onTokenRefresh).listen((token) {
      if (_user case final user?) unawaited(_save(user: user, token: token));
    });
    for (final wait in [...retryAfter, null]) {
      if (_user?.email != user.email) return; // এর মধ্যে অন্য কেউ লগইন করেছেন
      try {
        final token = await _getToken();
        if (token != null && token.isNotEmpty && await _save(user: user, token: token)) return;
      } catch (error) {
        debugPrint('push token: $error');
      }
      if (wait != null) await Future<void>.delayed(wait);
    }
  }

  Future<bool> _save({required AppUser user, required String token}) async {
    final key = '${user.email}|$token';
    if (_saved == key) return true;
    try {
      await _api.post('/api/v1/notification', data: {'token': token, 'email': user.email, 'name': user.name});
      _saved = key;
      await _mark(token);
      return true;
    } catch (error) {
      debugPrint('push registration: $error');
      return false;
    }
  }

  Future<void> _mark(String? token) async {
    try {
      await (token == null ? _storage.delete(key: _bound) : _storage.write(key: _bound, value: token));
    } catch (error) {
      debugPrint('push mark: $error');
    }
  }

  /// লগআউটের পর আগের জনের ব্যক্তিগত খবর (যেমন প্রশ্নের জবাব) এই ফোনে আর আসে না; সবার খবর আগের মতোই আসে।
  /// নেট না থাকলে চিহ্নটি থেকে যায়, পরের বার অ্যাপ খুললে আবার চেষ্টা হয়।
  Future<void> releaseDevice() => _releasing ??= _release().whenComplete(() => _releasing = null);

  Future<void> _release() async {
    _user = null;
    _saved = null;
    try {
      final token = await _storage.read(key: _bound);
      if (token == null) return;
      await _api.post('/api/v1/notification/release', data: {'token': token});
      await _mark(null);
    } catch (error) {
      debugPrint('push release: $error');
    }
  }
}
