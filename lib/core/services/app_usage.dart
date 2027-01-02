import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/update/app_update_service.dart';

/// কতজন অ্যাপ ব্যবহার করছেন, সার্ভার তা অ্যাপের অনুরোধ দেখেই গোনে। এখানে শুধু দুটি কাজ: অনুরোধে অ্যাপের
/// ভার্সনের নাম দেওয়া, আর পেছনে থাকা অ্যাপ আবার সামনে এলে সার্ভারকে জানানো (তখন অন্য কোনো অনুরোধ না-ও যেতে পারে)।
class AppUsage with WidgetsBindingObserver {
  AppUsage({ApiClient? api, DateTime Function()? now, Future<String> Function()? version})
      : _api = api ?? ApiClient.instance,
        _now = now ?? DateTime.now,
        _version = version ?? AppUpdateService.versionName {
    _told = _now();
  }

  final ApiClient _api;
  final DateTime Function() _now;
  final Future<String> Function() _version;
  static const _gap = Duration(hours: 1);
  late DateTime _told;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    String name;
    try {
      name = 'RBC-App/${await _version()}';
    } catch (_) {
      name = 'RBC-App'; // ভার্সন জানা না গেলেও গোনা চলে
    }
    _api.dio.options.headers['user-agent'] = name;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(back());
  }

  Future<void> back() async {
    final now = _now();
    if (!(_api.signedIn?.call() ?? false) || now.difference(_told) < _gap) return;
    final before = _told;
    _told = now;
    try {
      await _api.post('/api/v1/app-usage/open');
    } on DioException {
      _told = before; // নেট ছিল না: পরেরবার সামনে এলে আবার
    }
  }
}
