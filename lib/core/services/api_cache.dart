import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:rbc_flutter_professional/core/services/steady.dart';

/// অ্যাপ খোলা থাকতে একই তথ্য বারবার সার্ভার থেকে আনা হয় না।
/// সবটাই মেমোরিতে: অ্যাপ বন্ধ করলে মুছে যায়, পরেরবার নতুন তথ্য আসে।
class ApiCache extends Interceptor {
  ApiCache({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _saved = <String, ({DateTime at, Response<dynamic> res})>{};

  /// খোলা পাতার শেষ চেহারা (যেমন তহবিল), ফিরে এলে সাথে সাথে দেখাতে
  final pages = <String, Map<String, dynamic>>{};
  int _round = 0;

  static const _keep = Duration(minutes: 10), _money = Duration(seconds: 30);

  // লগইন, টিভির রিমোট, কার্যক্রমের ইতিহাস, তহবিলের প্রশ্ন ও জবাব, একটি পোস্ট ও তার কমেন্ট: সব সময় সার্ভার থেকে
  static final _never = RegExp(r'/api/auth/|/present/(session|tv|pair)|/api/v1/(audit|trash|documents|releases?)|/fcm-token|/funds/[^/]+/questions|/app-posts/[0-9a-f]{24}$');
  // এগুলো পাঠালে দেখার তথ্য বদলায় না
  static final _quiet = RegExp(r'/api/auth/(create|web-session)|/present/|/fcm-token|/api/v1/documents');

  static Duration? lifeOf(String path) => _never.hasMatch(path) ? null : path.contains('/api/v1/funds') ? _money : _keep;

  String _key(RequestOptions o) => '${o.headers['authorization'] ?? ''} ${o.uri}';

  bool _readable(RequestOptions o) => o.method == 'GET' && o.responseType == ResponseType.json && lifeOf(o.uri.path) != null;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_readable(options)) {
      final key = options.extra['cacheKey'] ??= _key(options), hit = _saved[key];
      options.extra['cacheRound'] = _round;
      if (hit != null && _now().difference(hit.at) < lifeOf(options.uri.path)!) {
        return handler.resolve(Response(requestOptions: options, data: _copy(hit.res.data), statusCode: hit.res.statusCode, headers: hit.res.headers));
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final o = response.requestOptions, key = o.extra['cacheKey'];
    if (o.method != 'GET' && !_quiet.hasMatch(o.uri.path)) {
      clear();
    } else if (key is String && response.statusCode == 200 && o.extra['cacheRound'] == _round) {
      // আনার মাঝখানে কেউ কিছু বদলালে (বা লগআউট করলে) পুরনো উত্তর রাখা হয় না
      _saved[key] = (at: _now(), res: Response(requestOptions: o, data: _copy(response.data), statusCode: 200, headers: response.headers));
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // পাঠানোর পর উত্তর না এলেও সার্ভারে বদল হয়ে থাকতে পারে
    final o = err.requestOptions;
    if (o.method != 'GET' && !_quiet.hasMatch(o.uri.path)) clear();
    handler.next(err);
  }

  /// কিছু যোগ-বদল-মোছা হলে বা টেনে রিফ্রেশ করলে
  void clear() {
    _round++;
    _saved.clear();
  }

  /// লগআউট বা অন্য অ্যাকাউন্ট: আগের জনের কিছুই থাকে না
  void forget() {
    clear();
    pages.clear();
  }

  static Object? _copy(Object? v) => switch (v) {
        Map<String, dynamic>() => <String, dynamic>{for (final e in v.entries) e.key: _copy(e.value)},
        List() => <dynamic>[for (final x in v) _copy(x)],
        _ => v,
      };

  /// অ্যাপ খোলার সময় আগেরবারের ছবি মুছে ফেলা; এবারের ছবি অ্যাপ বন্ধ করা পর্যন্ত থাকে
  static Future<void> dropOldImages() async {
    PaintingBinding.instance.imageCache.maximumSizeBytes = Steady.imageCacheBytes;
    try {
      await DefaultCacheManager().emptyCache().timeout(const Duration(seconds: 2));
    } catch (e) {
      debugPrint('image cache: $e');
    }
  }
}
