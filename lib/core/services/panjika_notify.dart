import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// দৈনিক পঞ্জিকা: ওয়েবসাইট প্রতিদিন সকালে ও রাতে এই টপিকে খবর পাঠায় (ওয়েবের api/push/daily)।
/// অ্যাপে নিজে থেকেই চালু থাকে; প্রোফাইল থেকে বন্ধ করা যায়।
class PanjikaNotify extends ChangeNotifier {
  PanjikaNotify._();
  static final instance = PanjikaNotify._();

  static const _topic = 'panjika-daily';
  static const _key = 'panjikaNotify';
  static const _storage = FlutterSecureStorage();

  bool enabled = true;

  /// অ্যাপ চালু হলে: ব্যবহারকারী বন্ধ না করে থাকলে যোগ দেয়।
  Future<void> start() async {
    enabled = await _storage.read(key: _key) != 'off';
    notifyListeners();
    if (enabled) await FirebaseMessaging.instance.subscribeToTopic(_topic);
  }

  /// অনুমতি না পেলে false।
  Future<bool> turnOn() async {
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) return false;
    await FirebaseMessaging.instance.subscribeToTopic(_topic);
    await _save(true);
    return true;
  }

  Future<void> turnOff() async {
    await FirebaseMessaging.instance.unsubscribeFromTopic(_topic);
    await _save(false);
  }

  Future<void> _save(bool on) async {
    enabled = on;
    await _storage.write(key: _key, value: on ? 'on' : 'off');
    notifyListeners();
  }
}
