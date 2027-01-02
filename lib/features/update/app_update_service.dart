import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

/// প্রকাশিত সর্বশেষ বিল্ডের তথ্য (GitHub Release-এর version.json)।
class AppRelease {
  const AppRelease({
    required this.versionName,
    required this.versionCode,
    required this.minVersionCode,
    required this.url,
    required this.size,
  });

  /// [abis] ফোনের প্রসেসরের তালিকা, সবচেয়ে উপযুক্তটি আগে (Android নিজে দেয়)।
  factory AppRelease.fromJson(Map<String, dynamic> json, List<String> abis) {
    final files = json['files'] as Map<String, dynamic>;
    final abi = abis.firstWhere(files.containsKey);
    final file = files[abi] as Map<String, dynamic>;
    return AppRelease(
      versionName: json['versionName'] as String,
      versionCode: json['versionCode'] as int,
      minVersionCode: json['minVersionCode'] as int,
      url: file['url'] as String,
      size: file['size'] as int,
    );
  }

  final String versionName;
  final int versionCode;
  final int minVersionCode;
  final String url;
  final int size;
}

String banglaDigits(String s) => s.replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

/// Android-এর দেওয়া ফল থেকে মানুষের বোঝার মতো কারণ। শেষে Android-এর নিজের লেখাও থাকে, স্ক্রিনশট দেখে কারণ ধরা যায়।
String installProblem(int status, String message) {
  final why = switch (status) {
    2 => 'ফোন বা ফোনের নিরাপত্তা অ্যাপ ইন্সটল আটকে দিয়েছে।',
    3 => 'ইন্সটল বাতিল হয়েছে। আবার চেষ্টা করে “আপডেট” চাপুন।',
    4 => 'ফাইলটি নষ্ট। আবার নামিয়ে চেষ্টা করুন।',
    5 => 'ফোনে থাকা অ্যাপটির সাথে এটি মেলেনি।',
    6 => 'ফোনে জায়গা কম। কিছু জায়গা খালি করে আবার চেষ্টা করুন।',
    7 => 'এই ফাইলটি এই ফোনের জন্য নয়।',
    _ => 'ফোন ইন্সটল শেষ করতে পারেনি।',
  };
  return message.isEmpty ? '$why (কারণ নম্বর ${banglaDigits('$status')})' : '$why\n$message';
}

enum ApkCheck { ok, broken, otherKey }

class AppUpdateService {
  AppUpdateService({Dio? dio})
      : _dio = dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 10), receiveTimeout: const Duration(seconds: 30)));

  // সরাসরি GitHub থেকে, তাই ওয়েবসাইট বন্ধ থাকলেও আপডেট চলে। রিপোজিটরি public থাকতে হবে।
  static const String _releases = 'https://github.com/subroto23/rbc_flutter/releases';

  /// পরীক্ষার বিল্ড আগে পরীক্ষার আপডেট খোঁজে, না থাকলে সবার জন্য প্রকাশিতটি। সবার অ্যাপ পরীক্ষার বিল্ড কখনো দেখে না।
  static const List<String> manifestUrls = [
    if (String.fromEnvironment('UPDATE_CHANNEL') == 'test') '$_releases/download/test/version.json',
    '$_releases/latest/download/version.json',
  ];
  static const MethodChannel _channel = MethodChannel('com.rbc15.rbc/update');

  final Dio _dio;
  String? _dir;

  static Future<String> installedVersion() async {
    final info = (await _channel.invokeMapMethod<String, dynamic>('info'))!;
    return banglaDigits('ভার্সন ${info['versionName']} (${info['versionCode']})');
  }

  /// শুধু সংখ্যা, যেমন "2.20.0"
  static Future<String> versionName() async => '${(await _channel.invokeMapMethod<String, dynamic>('info'))!['versionName']}';

  /// বাধ্যতামূলক আপডেট থাকলে সেটি, না থাকলে null। জানা না গেলে (যেমন ইন্টারনেট নেই) ত্রুটি দেয়।
  Future<AppRelease?> requiredUpdate() async {
    final (:release, :installed) = await latest();
    return release != null && installed < release.minVersionCode ? release : null;
  }

  /// প্রকাশিত সর্বশেষ সংস্করণ (কিছু প্রকাশ না হলে null) আর ফোনে এখন যেটি আছে তার নম্বর।
  Future<({AppRelease? release, int installed})> latest() async {
    if (!Platform.isAndroid) return (release: null, installed: 0);
    final info = (await _channel.invokeMapMethod<String, dynamic>('info'))!;
    _dir = info['dir'] as String;
    final installed = info['versionCode'] as int;
    try {
      return (release: AppRelease.fromJson(await _manifest(), (info['abis'] as List).cast<String>()), installed: installed);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return (release: null, installed: installed); // এখনো কিছু প্রকাশ হয়নি
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _manifest() async {
    for (final url in manifestUrls) {
      try {
        final res = await _dio.get<String>(url, options: Options(responseType: ResponseType.plain));
        return jsonDecode(res.data!) as Map<String, dynamic>;
      } on DioException {
        if (url == manifestUrls.last) rethrow;
      }
    }
    throw StateError('no manifest');
  }

  /// ফাইল নামায় এবং তার পথ ফেরত দেয়। আগে পুরো নামানো থাকলে আবার নামায় না, [again] দিলে নামায়।
  Future<String> download(AppRelease release, void Function(double progress) onProgress, {bool again = false}) async {
    final file = File('$_dir/rbc-${release.versionCode}.apk');
    if (!again && await file.exists() && await file.length() == release.size) return file.path;
    await for (final old in Directory(_dir!).list()) {
      await old.delete(recursive: true);
    }
    final part = File('${file.path}.part');
    await _dio.download(release.url, part.path, onReceiveProgress: (got, _) => onProgress((got / release.size).clamp(0, 1)));
    if (await part.length() != release.size) throw const FileSystemException('incomplete download');
    await part.rename(file.path);
    return file.path;
  }

  Future<ApkCheck> check(String path) async => switch (await _channel.invokeMethod<String>('check', {'path': path})) {
        'ok' => ApkCheck.ok,
        'other_key' => ApkCheck.otherKey,
        _ => ApkCheck.broken,
      };

  Future<bool> canInstall() async => await _channel.invokeMethod<bool>('canInstall') ?? false;
  Future<void> openInstallSettings() => _channel.invokeMethod('openInstallSettings');
  Future<void> install(String path) => _channel.invokeMethod('install', {'path': path});

  /// অন্যভাবে ইন্সটল, যাতে না হলে কারণ জানা যায়। সফল হলে Android এই অ্যাপ বন্ধ করে দেয়, তাই উত্তর আসে শুধু না হলে।
  Future<String> installWithReason(String path) async {
    final r = (await _channel.invokeMapMethod<String, dynamic>('installSession', {'path': path}))!;
    return installProblem(r['status'] as int, r['message'] as String);
  }
}
