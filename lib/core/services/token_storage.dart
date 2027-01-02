import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';

/// কিছু ফোনে (অন্য ফোন থেকে ব্যাকআপ ফেরানোর পর, বা ফোনের চাবি নষ্ট হলে) আগের গোপন তথ্য আর খোলা যায় না।
/// তখন সেটি মুছে নতুন করে শুরু হয়; না হলে অ্যাপ প্রতিবার খুলতেই আটকে যেত, লগইনও রাখা যেত না।
class TokenStorage {
  static const _key = 'currentUser';
  static const _storage = FlutterSecureStorage();

  Future<AppUser?> readUser() async {
    try {
      final raw = await _read();
      if (raw == null || raw.isEmpty) return null;
      final user = AppUser.fromJson(jsonDecode(raw));
      if (!user.isSessionValid || user.token.isEmpty) {
        await clear();
        return null;
      }
      return user;
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> saveUser(AppUser user) async {
    final value = jsonEncode(user.toJson());
    try {
      await _storage.write(key: _key, value: value);
    } catch (e) {
      debugPrint('login not saved: $e');
      await _wipe();
      try {
        await _storage.write(key: _key, value: value);
      } catch (e) {
        // রাখা না গেলেও এবারের মতো লগইন চলে
        debugPrint('login not saved: $e');
      }
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      debugPrint('login not cleared: $e');
      await _wipe();
    }
  }

  /// সাময়িক সমস্যায় লগইন যেন না হারায়, তাই একটু পরে আরেকবার
  Future<String?> _read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return _storage.read(key: _key);
    }
  }

  Future<void> _wipe() async {
    try {
      await _storage.deleteAll(aOptions: const AndroidOptions(resetOnError: true));
    } catch (e) {
      debugPrint('secure storage: $e');
    }
  }
}
