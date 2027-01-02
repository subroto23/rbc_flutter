import 'package:dio/dio.dart';
import 'package:rbc_flutter_professional/core/config/server_address.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';

class ApiClient {
  ApiClient([Dio? client, ServerAddress? server])
      : dio = client ?? _newDio(),
        server = server ?? ServerAddress.instance {
    if (client == null || server != null) {
      this.server.address.addListener(_useAddress);
      _useAddress();
    }
    dio.interceptors.add(cache);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (_wantsSession(options)) {
            final token = await tokenProvider!();
            if (token != null) {
              options.headers['authorization'] = 'Bearer $token';
            } else if (_signedIn && _membersOnly(options)) {
              // লগইন আছে, শুধু টোকেন এখন আনা যায়নি। অতিথি হিসেবে গেলে খালি তালিকা বা "লগইন করুন" আসত
              return handler.reject(_busy(options));
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
          // সার্ভার খুঁজে পাওয়া যাচ্ছে না: ঠিকানা বদলে থাকলে নতুনটিতে একবার আবার
          if (ServerAddress.unreachable(error) && !options.path.startsWith('http') && options.extra['moved'] != true) {
            await this.server.refresh();
            final now = this.server.address.value;
            if (now != options.baseUrl && now == dio.options.baseUrl) {
              options
                ..baseUrl = now
                ..extra['moved'] = true
                ..extra.remove('cacheKey');
              try {
                return handler.resolve(await dio.fetch(options));
              } on DioException catch (e) {
                return handler.next(e);
              }
            }
          }
          // টোকেন বাতিল হলে একবার নতুন টোকেন নিয়ে আবার
          if (error.response?.statusCode == 401 && _wantsSession(options) && options.extra['retried'] != true) {
            final token = await tokenProvider!(force: true);
            if (token != null) {
              options.extra['retried'] = true;
              options.headers['authorization'] = 'Bearer $token';
              try {
                return handler.resolve(await dio.fetch(options));
              } on DioException catch (e) {
                return handler.next(e);
              }
            }
          }
          final refused = error.response?.statusCode == 401 && _wantsSession(options) && _signedIn;
          handler.next(refused ? _busy(options) : error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient();

  static Dio _newDio() => Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 25),
          headers: {'Accept': 'application/json'},
        ),
      );

  final Dio dio;
  final ServerAddress server;
  final cache = ApiCache();

  void _useAddress() {
    dio.options.baseUrl = server.address.value;
    cache.clear();
  }

  /// লগইন করা থাকলে প্রতিটি অনুরোধে চলতি টোকেন যায় (AuthController বসায়)।
  Future<String?> Function({bool force})? tokenProvider;

  /// অ্যাপে কেউ লগইন করা আছে কি না (AuthController বসায়)।
  bool Function()? signedIn;
  bool get _signedIn => signedIn?.call() ?? false;

  /// তহবিলের হিসাব: লগইন ছাড়া সার্ভার ভুল না জানিয়ে খালি তালিকা দেয়। খোলা পাতাগুলো এর বাইরে।
  static bool _membersOnly(RequestOptions o) => o.path.startsWith('/api/v1/funds') && !o.path.contains('/public');

  /// অ্যাপে একবার লগইন করা মানুষকে আবার লগইন করতে বলা হয় না।
  static DioException _busy(RequestOptions o) => DioException(
        requestOptions: o,
        type: DioExceptionType.badResponse,
        response: Response(requestOptions: o, statusCode: 503, data: {'message': 'সার্ভারের সঙ্গে সংযোগ হয়নি। একটু পরে আবার চেষ্টা করুন।'}),
      );

  // লগইনের নিজের অনুরোধ Firebase-এর প্রমাণ নিয়ে যায়, সার্ভারের টোকেন নয়
  bool _wantsSession(RequestOptions o) =>
      tokenProvider != null && o.path != '/api/auth/create' && o.path != '/api/auth/web-session';

  Future<Response<dynamic>> get(String path, {String? token}) {
    return dio.get(path, options: _options(token));
  }

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    String? token,
    Options? options,
  }) {
    return dio.post(path, data: data, options: options ?? _options(token));
  }

  // নতুন যুক্ত করা পুট মেথড
  Future<Response<dynamic>> put(
    String path, {
    Object? data,
    String? token,
    Options? options,
  }) {
    return dio.put(path, data: data, options: options ?? _options(token));
  }

  Future<Response<dynamic>> delete(String path, {String? token}) {
    return dio.delete(path, options: _options(token));
  }

  Options _options(String? token) {
    return Options(
      headers: token == null || token.isEmpty
          ? {'Accept': 'application/json'}
          : {
              'Accept': 'application/json',
              'authorization': 'Bearer $token',
            },
    );
  }

  static String messageFrom(Object error) {
    final raw = error.toString();
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'সার্ভার থেকে সাড়া পেতে সময় লাগছে। আবার চেষ্টা করুন।';
      }
      if (error.response?.statusCode == 401) {
        return 'সেশন যাচাই করা যায়নি। আবার লগইন করুন।';
      }
      if (error.response?.statusCode == 403) {
        return 'এই তথ্য দেখার অনুমতি আপনার নেই।';
      }
      if (error.response?.statusCode == 404) {
        return 'তথ্য পাওয়া যায়নি।';
      }
      if (error.response?.statusCode != null && error.response!.statusCode! >= 500) {
        return 'সার্ভারে সমস্যা হচ্ছে। কিছুক্ষণ পর চেষ্টা করুন।';
      }
    }
    if (raw.contains('SocketException') || raw.contains('connection')) {
      return 'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।';
    }
    return 'অনুরোধটি সম্পন্ন করা যায়নি। আবার চেষ্টা করুন।';
  }
}