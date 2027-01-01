import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';

/// সার্ভারের চলতি ঠিকানা। ডোমেইন বদলালে অ্যাপ নিজে নতুনটি খুঁজে নেয়।
///
/// অ্যাপ এখানে লগইনের টোকেন পাঠায়, তাই ঠিকানা আসে শুধু দুই জায়গা থেকে, দুটোই https:
/// ১. এই রিপোজিটরির server.json (যাদের লেখার অনুমতি আছে শুধু তারাই বদলাতে পারে)
/// ২. আমাদের চলতি সার্ভার (সুপার অ্যাডমিন দেয়, সার্ভার আগে যাচাই করে যে নতুনটিও আমাদের)
class ServerAddress {
  ServerAddress({Dio? dio, Future<String?> Function() read = _readSaved, Future<void> Function(String) write = _writeSaved})
      : _read = read,
        _write = write,
        _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 12),
              headers: {'Accept': 'application/json'},
            ));

  static final ServerAddress instance = ServerAddress();
  static const rootUrl = 'https://raw.githubusercontent.com/subroto23/rbc_flutter/main/server.json';

  final Dio _dio;
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;

  final address = ValueNotifier<String>(AppConfig.backendUrl);
  Future<void>? _running;
  DateTime? _checked;

  static const _storage = FlutterSecureStorage();
  static Future<String?> _readSaved() => _storage.read(key: 'serverAddress');
  static Future<void> _writeSaved(String v) => _storage.write(key: 'serverAddress', value: v);

  /// আগেরবার পাওয়া ঠিকানা; অ্যাপ খোলার আগে একবার
  Future<void> load() async {
    try {
      address.value = clean(await _read().timeout(const Duration(seconds: 3))) ?? address.value;
    } catch (e) {
      debugPrint('server address: $e');
    }
  }

  /// নতুন ঠিকানা আছে কি না দেখা। একসাথে অনেকে ডাকলেও একবারই খোঁজে।
  Future<void> refresh({Duration notBefore = const Duration(seconds: 30)}) {
    final last = _checked;
    if (_running == null && last != null && DateTime.now().difference(last) < notBefore) return Future.value();
    return _running ??= _find().whenComplete(() {
      _checked = DateTime.now();
      _running = null;
    });
  }

  Future<void> _find() async {
    final root = await _root();
    final found = (root == null ? null : await _follow(root)) ?? (root == address.value ? null : await _follow(address.value));
    if (found == null || found == address.value) return;
    address.value = found;
    try {
      await _write(found);
    } catch (e) {
      debugPrint('server address: $e');
    }
  }

  Future<String?> _root() async {
    try {
      final res = await _dio.get<String>(rootUrl, options: Options(responseType: ResponseType.plain));
      return clean((jsonDecode(res.data!) as Map)['address']);
    } catch (_) {
      return null;
    }
  }

  /// [start] থেকে "নতুন ঠিকানা" ধরে এগিয়ে শেষ যে সার্ভার সাড়া দেয়; কেউ সাড়া না দিলে null
  Future<String?> _follow(String start) async {
    String? alive;
    String? next = start;
    for (var i = 0; i < 4 && next != null && next != alive; i++) {
      try {
        final res = await _dio.get<dynamic>('$next/api/v1/server', options: Options(validateStatus: (_) => true, followRedirects: false));
        if (isGone(res)) break;
        alive = next;
        final data = res.data;
        next = res.statusCode == 200 && data is Map ? clean(data['next']) : null;
      } catch (_) {
        break;
      }
    }
    return alive;
  }

  /// Vercel-এ সার্ভারটি আর নেই (নাম বদলেছে বা মুছে ফেলা হয়েছে)
  static bool isGone(Response<dynamic>? res) => const {'DEPLOYMENT_NOT_FOUND', 'DEPLOYMENT_DISABLED', 'DEPLOYMENT_PAUSED', 'DEPLOYMENT_DELETED'}.contains(res?.headers.value('x-vercel-error'));

  /// সার্ভারে পৌঁছানোই যায়নি, তাই ঠিকানা বদলেছে কি না দেখা দরকার
  static bool unreachable(DioException e) =>
      e.type == DioExceptionType.connectionError ||
      e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.badCertificate ||
      // ডোমেইন ছেড়ে দিলে সার্টিফিকেটের ভুলও আসে, সেটি Dio "unknown" বলে
      (e.type == DioExceptionType.unknown && '${e.error}'.contains('HandshakeException')) ||
      isGone(e.response);

  static String? clean(Object? value) {
    final url = value is String ? Uri.tryParse(value.trim()) : null;
    if (url == null || url.scheme != 'https' || !url.host.contains('.') || url.hasPort || url.userInfo.isNotEmpty || url.hasQuery || url.hasFragment) return null;
    return RegExp(r'^/*$').hasMatch(url.path) ? 'https://${url.host}' : null;
  }
}
