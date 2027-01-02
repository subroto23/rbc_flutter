import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rbc_flutter_professional/core/services/api_client.dart';
import 'package:rbc_flutter_professional/core/services/token_storage.dart';
import 'package:rbc_flutter_professional/features/auth/auth_controller.dart';
import 'package:rbc_flutter_professional/features/auth/identity.dart';
import 'package:rbc_flutter_professional/features/auth/user_model.dart';

String jwt(String role, {int minutes = 720, String email = 'a@b.c'}) {
  String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  final exp = DateTime.now().add(Duration(minutes: minutes)).millisecondsSinceEpoch ~/ 1000;
  return '${part({'alg': 'HS256'})}.${part({'email': email, 'name': 'A', 'role': role, 'exp': exp})}.x';
}

class FakeIdentity implements Identity {
  @override
  String? uid;
  @override
  String? get email => uid == null ? null : 'a@b.c';
  @override
  String? get name => 'A';
  @override
  String? get photo => null;
  @override
  Future<String?> idToken({bool refresh = false}) async => uid == null ? null : 'firebase-proof';
  @override
  Future<void> updateProfile({String? name, String? photo}) async {}
  @override
  Future<bool> signInWithGoogle() async {
    uid = 'u1';
    return true;
  }

  @override
  Future<void> signInWithEmail(String email, String password) async => uid = 'u1';
  @override
  Future<void> signUp(String name, String email, String password) async => uid = 'u1';
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> resendVerification() async {}
  @override
  Future<void> signOut() async => uid = null;
}

class MemoryStorage extends TokenStorage {
  AppUser? saved;
  @override
  Future<AppUser?> readUser() async => saved;
  @override
  Future<void> saveUser(AppUser user) async => saved = user;
  @override
  Future<void> clear() async => saved = null;
}

void main() {
  late FakeIdentity identity;
  late MemoryStorage storage;
  late List<RequestOptions> sent;
  late (int, Object?) Function(RequestOptions) server;
  late ApiClient api;

  AuthController make() => AuthController(identity: identity, storage: storage, api: api, register: (_) async {});

  setUp(() {
    identity = FakeIdentity();
    storage = MemoryStorage();
    sent = [];
    final dio = Dio(BaseOptions(baseUrl: 'https://server.test'));
    dio.httpClientAdapter = _Adapter((o) {
      sent.add(o);
      return server(o);
    });
    api = ApiClient(dio);
  });

  test('login sends the Firebase proof and keeps the server role', () async {
    server = (_) => (200, jwt('rbc'));
    final auth = make();
    expect(await auth.loginWithGoogle(), isTrue);
    expect(sent.single.path, '/api/auth/create');
    expect(sent.single.headers['authorization'], 'Bearer firebase-proof');
    expect(auth.user!.role, 'rbc');
    expect(storage.saved!.token, auth.user!.token);
  });

  test('a login the server refuses leaves nobody signed in and shows the reason', () async {
    server = (_) => (403, {'message': 'অ্যাকাউন্টটি বন্ধ করা হয়েছে'});
    final auth = make();
    expect(await auth.loginWithGoogle(), isFalse);
    expect(auth.error, 'অ্যাকাউন্টটি বন্ধ করা হয়েছে');
    expect(identity.uid, isNull);
    expect(auth.isAuthenticated, isFalse);
  });

  test('requests carry the token without each screen passing it', () async {
    server = (o) => (200, o.path == '/api/auth/create' ? jwt('rbc') : []);
    final auth = make();
    await auth.loginWithGoogle();
    await api.get('/api/v1/earns?search=');
    expect(sent.last.headers['authorization'], 'Bearer ${auth.user!.token}');
  });

  test('an expiring token is renewed first, once for parallel requests', () async {
    server = (o) => (200, o.path == '/api/auth/create' ? jwt('rbc') : []);
    identity.uid = 'u1';
    final auth = make();
    auth.user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt('rbc', minutes: 1), role: 'rbc');
    await Future.wait([api.get('/x'), api.get('/y')]);
    expect(sent.where((o) => o.path == '/api/auth/create'), hasLength(1));
  });

  test('a refused token is renewed and the request sent again, only once', () async {
    server = (o) => o.path == '/api/auth/create' ? (200, jwt('rbc')) : (401, {'message': 'no'});
    final auth = make();
    await auth.loginWithGoogle();
    sent.clear();
    await expectLater(api.get('/x'), throwsA(isA<DioException>()));
    expect(sent.map((o) => o.path), ['/x', '/api/auth/create', '/x']);
  });

  test('a signed-in person is never asked to log in again by the fund', () async {
    server = (o) => o.path == '/api/auth/create' ? (500, 'x') : (200, {'payload': []});
    identity.uid = 'u1';
    final auth = make()..user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt('rbc', minutes: -5), role: 'rbc');
    // তহবিল: অতিথি হিসেবে অনুরোধ যায় না, কারণ জানানো হয়
    await expectLater(
      api.get('/api/v1/funds'),
      throwsA(isA<DioException>().having((e) => (e.response!.data as Map)['message'], 'message', contains('একটু পরে'))),
    );
    expect(sent.where((o) => o.path == '/api/v1/funds'), isEmpty);
    // খোলা পাতা আগের মতোই চলে
    await api.get('/api/v1/funds/public-list');
    expect(sent.last.path, '/api/v1/funds/public-list');
    // সার্ভার ঠিক হলে একই লগইনেই চলে
    server = (o) => (200, o.path == '/api/auth/create' ? jwt('rbc') : {'payload': []});
    await api.get('/api/v1/funds');
    expect(sent.last.headers['authorization'], 'Bearer ${auth.user!.token}');
  });

  test('one passing server fault is retried without the person noticing', () async {
    var tries = 0;
    server = (o) => o.path == '/api/auth/create' ? (++tries == 1 ? (503, 'x') : (200, jwt('rbc'))) : (200, []);
    identity.uid = 'u1';
    make().user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt('rbc', minutes: -5), role: 'rbc');
    await api.get('/api/v1/funds');
    expect(sent.last.headers['authorization'], isNotNull);
  });

  test('guests send no token', () async {
    server = (_) => (200, []);
    make();
    await api.get('/x');
    expect(sent.single.headers.containsKey('authorization'), isFalse);
  });

  test('a session saved by the old app, without proof, asks for login again', () async {
    storage.saved = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 'old', role: 'admin');
    final auth = make();
    await auth.bootstrap();
    expect(auth.isAuthenticated, isFalse);
    expect(storage.saved, isNull);
  });

  test('without internet a signed-in person stays signed in', () async {
    server = (_) => throw DioException.connectionError(requestOptions: RequestOptions(), reason: 'offline');
    identity.uid = 'u1';
    storage.saved = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt('rbc', minutes: -5), role: 'rbc');
    final auth = make();
    await auth.bootstrap();
    expect(await auth.freshToken(), isNull);
    expect(auth.isAuthenticated, isTrue);
  });

  for (final (status, body) in [(401, {'message': 'যাচাই করা যায়নি'}), (403, 'Forbidden'), (500, 'error')]) {
    test('a passing server fault ($status) does not sign anyone out', () async {
      server = (_) => (status, body);
      identity.uid = 'u1';
      storage.saved = AppUser(email: 'a@b.c', name: 'A', photo: '', token: jwt('rbc', minutes: -5), role: 'rbc');
      final auth = make();
      await auth.bootstrap();
      expect(await auth.freshToken(force: true), isNull);
      expect(auth.isAuthenticated, isTrue);
      expect(storage.saved, isNotNull);
    });
  }

  test('a login lasts two years from the last use', () {
    final made = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'rbc');
    expect(made.expiresAt.difference(DateTime.now()).inDays, greaterThanOrEqualTo(729));
    final old = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 't', role: 'rbc', expiresAt: DateTime.now().subtract(const Duration(days: 1)));
    expect(AppUser.fromJson(old.toJson()).isSessionValid, isFalse);
  });

  test('a disabled account is signed out at the next renewal', () async {
    server = (_) => (403, {'message': 'x'});
    identity.uid = 'u1';
    final auth = make();
    auth.user = AppUser(email: 'a@b.c', name: 'A', photo: '', token: 'bad', role: 'rbc');
    await auth.freshToken();
    expect(auth.isAuthenticated, isFalse);
  });
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);
  final (int, Object?) Function(RequestOptions) answer;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<List<int>>? body, Future<void>? cancel) async {
    final (status, data) = answer(options);
    final text = data is String ? data : jsonEncode(data);
    return ResponseBody.fromString(text, status, headers: {
      'content-type': [data is String ? 'text/html' : 'application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}
