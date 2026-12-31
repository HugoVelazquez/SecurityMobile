import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'dart:io';

import '../../core/storage/auth_store.dart';
import '../../core/storage/token_storage.dart';

class ApiClient {
  final Dio _dio;
  final TokenStorage _tokenStorage;

  ApiClient({
    required Dio dio,
    required TokenStorage tokenStorage,
    required String baseUrl,
  }) : _dio = dio,
       _tokenStorage = tokenStorage {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    _dio.options.headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    _dio.interceptors.add(AuthInterceptor(tokenStorage: _tokenStorage));
    _dio.interceptors.add(LogInterceptor());
    _dio.interceptors.add(ErrorInterceptor());

    _setupCertificatePinning();
  }

  void _setupCertificatePinning() async {
    final byteData = await rootBundle.load('assets/certs/local-ca.crt');
    final securityContext = SecurityContext()
      ..setTrustedCertificates(bytes: byteData.buffer.asUint8List());

    final httpClient = HttpClient(context: securityContext);
    _dio.httpClientAdapter = IOHttpClientAdapter(createClient: () => httpClient);
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? queryParameters}) async {
    final response = await _dio.get(path, queryParameters: queryParameters);
    return response.data;
  }

  Future<T> post<T>(String path, {dynamic data}) async {
    final response = await _dio.post(path, data: data);
    return response.data;
  }

  Future<T> put<T>(String path, {dynamic data}) async {
    final response = await _dio.put(path, data: data);
    return response.data;
  }

  Future<T> delete<T>(String path) async {
    final response = await _dio.delete(path);
    return response.data;
  }
}

class AuthInterceptor extends Interceptor {
  final TokenStorage _tokenStorage;

  AuthInterceptor({required TokenStorage tokenStorage})
      : _tokenStorage = tokenStorage;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    return handler.next(options);
  }
}

class LogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('🌐 REQUEST: ${options.method} ${options.path}');
    return handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    debugPrint('✅ RESPONSE: ${response.statusCode} ${response.requestOptions.path}');
    return handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('❌ ERROR: ${err.response?.statusCode} ${err.requestOptions.path}');
    return handler.next(err);
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      debugPrint('Token expired — clearing tokens');
    }
    return handler.next(err);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = TokenStorage(
    const FlutterSecureStorage(),
  );
  return ApiClient(
    dio: Dio(),
    tokenStorage: tokenStorage,
    baseUrl: 'https://192.168.0.230:57357',
  );
});

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
