import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// কম মেমোরির ফোন ওয়েব পাতা আঁকার আলাদা প্রক্রিয়াটি বন্ধ করে দিলে Android পুরো অ্যাপই বন্ধ করত (WebGuard.kt)।
/// এখন অ্যাপ থাকে, শুধু [gone] ডাকা হয়: পাতাটি তখন নতুন করে খুলতে হয়, আগের controller আর চলে না।
class WebGuard {
  WebGuard._();

  static const _channel = MethodChannel('rbc/web_guard');
  static final _watched = <int, VoidCallback>{};
  static bool _listening = false;

  /// setNavigationDelegate-এর পরে ডাকতে হয়। ফেরত: পাতা বন্ধ হলে যা ডাকতে হবে।
  static VoidCallback watch(WebViewController web, VoidCallback gone) {
    final platform = web.platform;
    if (platform is! AndroidWebViewController) return () {};
    if (!_listening) {
      _listening = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'gone') _watched.remove(call.arguments)?.call();
      });
    }
    final id = platform.webViewIdentifier;
    _watched[id] = gone;
    _channel.invokeMethod<void>('guard', id).catchError((Object e) => debugPrint('web guard: $e'));
    return () => _watched.remove(id);
  }
}
