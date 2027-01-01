import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/core/config/site_links.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/features/fund/common.dart';

typedef CastLink = ({String code, String token});

/// টিভির নিয়ন্ত্রণে সমস্যা; gone হলে সংযোগ শেষ, আবার কোড লাগবে
class CastError implements Exception {
  const CastError(this.message, {this.status = 0});

  final String message;
  final int status;

  bool get gone => status == 403 || status == 404;
  bool get offline => status == 0;
}

const castPages = [
  (path: '/', label: 'হোম', sub: 'প্রথম পাতা', icon: '🏠', color: 0xFF3D4BD6),
  (path: '/posts/all', label: 'সংবাদ', sub: 'সব খবর ও ছবি', icon: '📰', color: 0xFF0F86A8),
  (path: '/upcomming', label: 'উৎসব', sub: 'আসছে যা কিছু', icon: '🪔', color: 0xFFD9480F),
  (path: '/panjika', label: 'পঞ্জিকা', sub: 'দিনক্ষণ ক্যালেন্ডার', icon: '📅', color: 0xFF9B4DD8),
  (path: '/ajker-bangla-tarikh', label: 'আজকের তারিখ', sub: 'বাংলা দিন, তিথি', icon: '🌅', color: 0xFFE0751A),
  (path: '/weather', label: 'আবহাওয়া', sub: 'এলাকার আবহাওয়া', icon: '⛅', color: 0xFF13955F),
  (path: '/signup', label: 'রেজিস্ট্রেশন', sub: 'কীভাবে যুক্ত হবেন', icon: '✍️', color: 0xFFD6336C),
];

final _block = RegExp(r'^/(dashboard|present|tv|cast|login|signup/|reset-password|api|earn-view|spend-view|pujacada|pujacalculation)(/|\?|#|$)', caseSensitive: false);

/// সবার দেখার পাতাই শুধু টিভিতে যায় (সার্ভারও একই নিয়মে যাচাই করে)
bool castable(String p) => RegExp(r'^/(?![/\\])').hasMatch(p) && p.length <= 300 && !_block.hasMatch(p);

/// মানুষের দেওয়া লিংক থেকে টিভিতে খোলার পথ; অন্য সাইট হলে বা পাতাটি না দেখানো গেলে বার্তাসহ CastError
String castPath(String raw) {
  var p = raw.trim();
  if (p.isEmpty) throw const CastError('লিংকটি ঠিক নেই', status: 400);
  if (!p.startsWith('/')) {
    final url = p.contains('://') ? p : 'https://$p';
    if (!isOwnSite(url)) throw const CastError('শুধু এই ওয়েবসাইটের লিংক টিভিতে খোলা যায়', status: 400);
    final u = Uri.parse(url);
    p = '${u.path.isEmpty ? '/' : u.path}${u.hasQuery ? '?${u.query}' : ''}';
  }
  if (!castable(p)) throw const CastError('এই পাতাটি টিভিতে দেখানো যায় না (সদস্যদের বা হিসাবের পাতা)', status: 400);
  return p;
}

String castLabel(String p) {
  final clean = p.split(RegExp('[?#]')).first;
  for (final x in castPages) {
    if (x.path == clean) return x.label;
  }
  if (clean.startsWith('/post/view/')) return 'একটি সংবাদ';
  if (clean.startsWith('/posts/all')) return 'সংবাদ';
  if (clean.startsWith('/panjika')) return 'পঞ্জিকা';
  return clean;
}

/// ফোন ↔ টিভি: জোড়া ১২ ঘণ্টা মনে থাকে
class CastApi {
  CastApi._();

  static const _store = FlutterSecureStorage(), _hours = 12;

  static Future<J> call(String method, String code, {String? token, J? body}) async {
    try {
      final r = await ApiClient.instance.dio.request<dynamic>(
        '/api/v1/present/tv/$code/web',
        data: body,
        options: Options(method: method, headers: {if (token != null) 'x-cast-token': token}, receiveTimeout: const Duration(seconds: 12)),
      );
      return mapOf(r.data);
    } on DioException catch (e) {
      if (e.response == null) throw const CastError('ইন্টারনেট সংযোগ নেই');
      final m = mapOf(e.response!.data)['message'];
      throw CastError(truthy(m) ? '$m' : 'পাঠানো গেল না', status: e.response!.statusCode ?? 500);
    }
  }

  static Future<J> _saved() async {
    try {
      return mapOf(jsonDecode(await _store.read(key: 'cast') ?? '{}'));
    } catch (e) {
      debugPrint('cast: $e');
      return {};
    }
  }

  static Future<void> _write(J v) async {
    try {
      await _store.write(key: 'cast', value: jsonEncode(v));
    } catch (e) {
      debugPrint('cast: $e');
    }
  }

  /// চালু সংযোগ, শেষবারের কোড ও দেওয়া নাম
  static Future<({CastLink? link, String code, String name})> saved() async {
    final s = await _saved(), live = truthy(s['token']) && numOf(s['exp']) > DateTime.now().millisecondsSinceEpoch;
    return (link: live ? (code: str(s['code']), token: str(s['token'])) : null, code: str(s['code']), name: str(s['name']));
  }

  static Future<CastLink> pair(String code, String name, String path) async {
    final j = await call('POST', code, body: {'name': name, if (path.isNotEmpty) 'path': path});
    final token = str(j['token']);
    if (token.isEmpty) throw const CastError('যুক্ত করা গেল না, আবার চেষ্টা করুন', status: 500);
    return remember(code, token, name: name);
  }

  /// টিভি জোড়ার পর: ওয়েবসাইট ও হিসাবের স্লাইড একই সংযোগে চলে
  static Future<CastLink> remember(String code, String token, {String? name}) async {
    await _write({...await _saved(), 'code': code, 'token': token, if (name != null) 'name': name, 'exp': DateTime.now().add(const Duration(hours: _hours)).millisecondsSinceEpoch});
    return (code: code, token: token);
  }

  static Future<void> forget() async => _write((await _saved())..remove('token'));
}
