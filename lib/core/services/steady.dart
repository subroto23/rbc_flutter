import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// কম মেমোরি বা পুরনো ফোনেও অ্যাপ যেন বন্ধ না হয়ে যায়, তার ব্যবস্থাগুলো এক জায়গায়।
class Steady {
  Steady._();

  /// ফোনের মোট মেমোরি (MB); জানা না গেলে null
  static final int? memoryMb = _memory();

  /// ২ জিবি বা তার কম মেমোরির ফোন (কিছু অংশ ফোন নিজে রাখে, তাই ২১০০)
  static bool get small => (memoryMb ?? 4096) <= 2100;

  /// একটি ছবির সবচেয়ে বড় পাশ (পিক্সেল); এর বেশি খুললে দেখতে ভালো হয় না, শুধু মেমোরি যায়
  static int get maxSide => small ? 1280 : 2400;

  static int get imageCacheBytes => (small ? 40 : 120) << 20;

  static int? _memory() {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return parseMemory(File('/proc/meminfo').readAsStringSync());
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  static int? parseMemory(String info) {
    final kb = RegExp(r'MemTotal:\s*(\d+) kB').firstMatch(info)?.group(1);
    return kb == null ? null : int.parse(kb) ~/ 1024;
  }

  /// কোনো অংশে ভুল হলে অ্যাপ চলতেই থাকে: ভুলটি লেখা হয়, আর সেই অংশে ছোট একটি বার্তা দেখায়
  static void watchErrors() {
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('uncaught: $error\n$stack');
      return true;
    };
    if (kReleaseMode) ErrorWidget.builder = (_) => const BrokenPart();
  }

  /// পুরনো Android (৭.০) নতুন সার্টিফিকেটের মূল কর্তৃপক্ষকে চেনে না, তাই সার্ভারে ঢুকতে পারে না।
  /// তাদের প্রকাশ্য মূল সার্টিফিকেট অ্যাপের সাথেই থাকে; ফোনের নিজের তালিকা আগের মতোই চলে।
  static Future<void> trustNewRoots() async {
    final pem = await rootBundle.loadString('assets/ca/roots.pem');
    // একটি একটি করে: নতুন ফোনে এর কোনোটি আগে থেকেই থাকতে পারে
    for (final one in RegExp(r'-----BEGIN CERTIFICATE-----[^-]+-----END CERTIFICATE-----').allMatches(pem)) {
      try {
        SecurityContext.defaultContext.setTrustedCertificatesBytes(ascii.encode(one[0]!));
      } catch (e) {
        debugPrint('roots: $e');
      }
    }
  }

  /// বড় ছবি ছোট মাপে খোলার হিসাব; ছোট ছবি যেমন আছে তেমনই (null)
  static ui.TargetImageSize? fit(int width, int height) {
    final side = max(width, height);
    if (side <= maxSide) return null;
    final k = maxSide / side;
    return ui.TargetImageSize(width: max(1, (width * k).round()), height: max(1, (height * k).round()));
  }
}

/// অ্যাপের সব ছবি (নেট, ফাইল, অ্যাপের ভেতরের) এখান দিয়ে খোলে, তাই মাপের সীমা এক জায়গাতেই
class SteadyBinding extends WidgetsFlutterBinding {
  static WidgetsBinding ensureInitialized() {
    SteadyBinding();
    return WidgetsBinding.instance;
  }

  @override
  Future<ui.Codec> instantiateImageCodecWithSize(ui.ImmutableBuffer buffer, {ui.TargetImageSizeCallback? getTargetSize}) {
    return super.instantiateImageCodecWithSize(buffer, getTargetSize: (w, h) {
      final asked = getTargetSize?.call(w, h);
      if (asked?.width != null || asked?.height != null) return asked!;
      return Steady.fit(w, h) ?? const ui.TargetImageSize();
    });
  }
}

/// পাতার যে অংশ দেখানো গেল না
class BrokenPart extends StatelessWidget {
  const BrokenPart({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Text(
            'এই অংশটি দেখানো যাচ্ছে না। পেছনে গিয়ে আবার খুলুন।',
            style: TextStyle(fontSize: 14, color: Color(0xff8a8a99), decoration: TextDecoration.none, fontWeight: FontWeight.w400),
          ),
        ),
      );
}
