import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/notification_service.dart';
import 'package:rbc_flutter_professional/core/services/token_storage.dart';
import 'package:rbc_flutter_professional/features/auth/identity.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';

/// লগইনের প্রমাণ Firebase দেয়; সার্ভার সেটি যাচাই করে ১২ ঘণ্টার টোকেন দেয় (ওয়েবের মতোই)।
/// মেয়াদ শেষ হওয়ার আগে টোকেন নিজে থেকে বদলায়, তাই বারবার লগইন লাগে না।
class AuthController extends ChangeNotifier {
  AuthController({Identity? identity, TokenStorage? storage, ApiClient? api, Future<void> Function(AppUser)? register, Future<void> Function()? release})
      : _identity = identity ?? FirebaseIdentity(),
        _storage = storage ?? TokenStorage(),
        _api = api ?? ApiClient.instance,
        _register = register ?? NotificationService.instance.registerDevice,
        _release = release ?? (register == null ? NotificationService.instance.releaseDevice : () async {}) {
    _api
      ..tokenProvider = freshToken
      ..signedIn = () => isAuthenticated;
  }

  final Identity _identity;
  final TokenStorage _storage;
  final ApiClient _api;
  final Future<void> Function(AppUser) _register;
  final Future<void> Function() _release;

  AppUser? user;
  bool isBootstrapping = true;
  bool isBusy = false;
  String? error;
  Future<AppUser>? _exchange;

  bool get isAuthenticated => user != null;
  String? get uid => user == null ? null : _identity.uid;

  Future<void> bootstrap() async {
    isBootstrapping = true;
    notifyListeners();
    try {
      final saved = await _storage.readUser();
      // আগের ভার্সনে লগইন করা থাকলেও প্রমাণ নেই, তাই একবার নতুন করে লগইন লাগবে
      if (_identity.uid != null) {
        if (saved != null && _sameEmail(saved.email, _identity.email)) {
          user = saved;
        } else {
          await _exchangeToken();
        }
      } else if (saved != null) {
        await _storage.clear();
      }
    } catch (e) {
      debugPrint('session: $e');
    }
    isBootstrapping = false;
    notifyListeners();

    if (user != null) {
      unawaited(_register(user!));
      unawaited(_refreshRole());
    } else {
      unawaited(_release()); // লগআউটের সময় নেট না থাকলে এখন
    }
  }

  /// সার্ভারের টোকেন; মেয়াদ কাছে এলে বা [force] দিলে নতুনটি। লগইন না থাকলে null।
  Future<String?> freshToken({bool force = false, bool again = true}) async {
    final current = user;
    if (_identity.uid == null) return null;
    if (!force && current != null && _secondsLeft(current.token) > 300) return current.token;
    try {
      return (await _exchangeToken()).token;
    } on DioException catch (e) {
      // সার্ভার নিজে জানালে যে অ্যাকাউন্ট বন্ধ (403 ও কারণ), তবেই লগআউট।
      // 401 মানে সার্ভার এখন প্রমাণ যাচাই করতে পারেনি; প্রমাণটি Firebase এইমাত্র দিয়েছে, তাই লগইন থাকে।
      final data = e.response?.data;
      final status = e.response?.statusCode ?? 0;
      if (status == 403 && data is Map && data['message'] != null) await logout();
      // সার্ভার সবে জাগছে বা এক মুহূর্তের সমস্যা: একবার নিজে থেকে আবার
      if (again && (status == 401 || status >= 500)) {
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        return freshToken(force: force, again: false);
      }
      return null;
    } catch (e) {
      debugPrint('token: $e');
      if (RegExp('user-disabled|user-token-expired|user-not-found').hasMatch('$e')) await logout();
      return null;
    }
  }

  /// অ্যাপের ভেতরের ওয়েব পাতার জন্য একবারের টোকেন।
  Future<String> webToken() async {
    final proof = await _identity.idToken();
    if (proof == null) throw StateError('not signed in');
    final res = await _api.post('/api/auth/web-session', token: proof);
    return '${(res.data as Map)['token']}';
  }

  Future<bool> loginWithGoogle() => _login(_identity.signInWithGoogle);

  Future<bool> loginWithEmail(String email, String password) => _login(() async {
        await _identity.signInWithEmail(email, password);
        return true;
      });

  Future<bool> signUp(String name, String email, String password) => _login(() async {
        await _identity.signUp(name, email, password);
        return true;
      });

  /// ভুল হলে কারণ, ঠিক হলে null।
  Future<String?> resetPassword(String email) async {
    try {
      await _identity.resetPassword(email);
      return null;
    } catch (e) {
      return _friendlyError(e);
    }
  }

  /// নাম ও ছবি বদলে নতুন টোকেন আনা হয়, তাই সব পাতায় সাথে সাথে নতুনটি দেখায়।
  Future<void> updateProfile(String name, {String? photo}) async {
    await _identity.updateProfile(name: name, photo: photo);
    await _exchangeToken();
  }

  Future<bool> _login(Future<bool> Function() signIn) async {
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      if (!await signIn()) {
        error = 'লগইন বাতিল করা হয়েছে';
        return false;
      }
      final signedUser = await _exchangeToken();
      unawaited(_register(signedUser));
      return true;
    } catch (e) {
      debugPrint('login: $e');
      error = _friendlyError(e);
      if (e is DioException && e.response?.statusCode == 403) {
        try {
          await _identity.resendVerification();
        } catch (_) {
          // একটু আগেই পাঠানো হয়ে থাকলে Firebase আবার পাঠায় না
        }
      }
      // সার্ভার না মানলে অর্ধেক লগইন রাখা হয় না
      try {
        await _identity.signOut();
      } catch (_) {}
      user = null;
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<AppUser> _exchangeToken() =>
      _exchange ??= _doExchange().whenComplete(() => _exchange = null);

  Future<AppUser> _doExchange() async {
    final uid = _identity.uid;
    final proof = await _identity.idToken(refresh: true);
    if (proof == null) throw StateError('not signed in');
    final res = await _api.post('/api/auth/create', data: {'name': _identity.name ?? ''}, token: proof);
    if (_identity.uid != uid) throw StateError('account changed');
    final token = '${res.data}';
    final claims = JwtDecoder.decode(token);
    final email = '${claims['email'] ?? _identity.email ?? ''}';
    final next = AppUser(
      email: email,
      name: '${claims['name'] ?? _identity.name ?? email.split('@').first}',
      photo: _identity.photo ?? '',
      token: token,
      role: '${claims['role'] ?? 'user'}',
      loginAt: user?.email == email ? user!.loginAt : null,
    );
    if (user?.email != email) _api.cache.forget();
    user = next;
    await _storage.saveUser(next);
    notifyListeners();
    return next;
  }

  /// অ্যাডমিন রোল বদলালে পরেরবার অ্যাপ খুললেই মেনু বদলায়।
  Future<void> _refreshRole() async {
    try {
      final res = await _api.get('/api/auth/single/user');
      final role = res.data is Map ? '${(res.data as Map)['role'] ?? 'user'}' : null;
      if (role != null && user != null && role != user!.role) {
        user = AppUser.fromJson({...user!.toJson(), 'role': role});
        await _storage.saveUser(user!);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('role: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _identity.signOut();
    } catch (_) {}
    await _storage.clear();
    _api.cache.forget();
    user = null;
    notifyListeners();
    unawaited(_release());
  }

  static bool _sameEmail(String a, String? b) => a.toLowerCase() == (b ?? '').toLowerCase();

  static int _secondsLeft(String token) {
    try {
      return JwtDecoder.getRemainingTime(token).inSeconds;
    } catch (_) {
      return 0;
    }
  }

  String _friendlyError(Object error) {
    final raw = '$error';
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) return data['message'] as String;
      return ApiClient.messageFrom(error);
    }
    if (raw.contains('sign_in_failed') || raw.contains('ApiException: 10')) {
      return 'Google লগইন এই বিল্ডে চালু হয়নি। ই-মেইল দিয়ে লগইন করুন অথবা অ্যাডমিনকে জানান।';
    }
    if (RegExp('invalid-credential|wrong-password|user-not-found|invalid-login').hasMatch(raw)) {
      return 'ই-মেইল অথবা পাসওয়ার্ড সঠিক নয়';
    }
    if (raw.contains('email-already-in-use')) return 'এই ই-মেইল দিয়ে আগেই অ্যাকাউন্ট খোলা হয়েছে';
    if (raw.contains('invalid-email')) return 'সঠিক ই-মেইল লিখুন';
    if (raw.contains('weak-password')) return 'পাসওয়ার্ড কমপক্ষে ৬ অক্ষরের হতে হবে';
    if (raw.contains('too-many-requests')) return 'অনেকবার চেষ্টা হয়েছে, কিছুক্ষণ পর আবার চেষ্টা করুন';
    if (raw.contains('network') || raw.contains('SocketException')) {
      return 'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।';
    }
    return 'লগইন করা যায়নি। আবার চেষ্টা করুন।';
  }
}
