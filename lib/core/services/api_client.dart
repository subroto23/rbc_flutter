import 'package:dio/dio.dart';
import 'package:rbc_flutter_professional/core/config/app_config.dart';
import 'package:rbc_flutter_professional/core/services/api_cache.dart';

class ApiClient {
  ApiClient([Dio? client]) : dio = client ?? _newDio() {
    dio.interceptors.add(cache);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (_wantsSession(options)) {
            final token = await tokenProvider!();
            if (token != null) options.headers['authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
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
          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient();

  static Dio _newDio() => Dio(
        BaseOptions(
          baseUrl: AppConfig.backendUrl,
          connectTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 25),
          headers: {'Accept': 'application/json'},
        ),
      );

  final Dio dio;
  final cache = ApiCache();

  /// লগইন করা থাকলে প্রতিটি অনুরোধে চলতি টোকেন যায় (AuthController বসায়)।
  Future<String?> Function({bool force})? tokenProvider;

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