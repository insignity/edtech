import 'package:dio/dio.dart';
import 'package:edtech/core/api/interceptors/rate_limit_interceptor.dart';
import 'package:edtech/core/api/interceptors/token_interceptor.dart';
import 'package:edtech/core/api/rate_limit.dart';
import 'package:edtech/core/services/session/session_events.dart';
import 'package:edtech/core/services/token/token_service.dart';

import '../utils/types.dart';
import 'interceptors/http_log_interceptor.dart';

class ApiClient {
  final Dio _dio;
  final TokenService _tokenService;
  final SessionEvents _sessionEvents;
  final RateLimiter _rateLimiter;

  ApiClient(
    String baseUrl, {
    required TokenService tokenService,
    required SessionEvents sessionEvents,
    required RateLimiter rateLimiter,
  }) : _tokenService = tokenService,
       _sessionEvents = sessionEvents,
       _rateLimiter = rateLimiter,
       _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 10),
           headers: {'Content-Type': 'application/json'},
         ),
       ) {
    _dio.interceptors.addAll([
      // First in line: a request the server has already rate-limited should
      // never reach the token refresh or the wire.
      RateLimitInterceptor(_rateLimiter),
      TokenInterceptor(
        _tokenService,
        baseUrl: baseUrl,
        sessionEvents: _sessionEvents,
      ),
      HttpLogInterceptor(),
    ]);
  }

  Future<Response> get(
    String path, {
    Json? params,
    Json? data,
    bool putToken = true,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: params,
        data: data,
        options: Options(extra: {'putToken': putToken}),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  Future<Response> post(
    String path, {
    Json? params,
    Json? data,
    bool putToken = true,
  }) async {
    try {
      return await _dio.post(
        path,
        queryParameters: params,
        data: data,
        options: Options(extra: {'putToken': putToken}),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  /// [data] may be a [FormData] for a file upload, in which case Dio sets the
  /// multipart content type itself.
  Future<Response> patch(
    String path, {
    Json? params,
    Object? data,
    bool putToken = true,
  }) async {
    try {
      return await _dio.patch(
        path,
        queryParameters: params,
        data: data,
        options: Options(extra: {'putToken': putToken}),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
  }

  Future<Response> delete(
    String path, {
    Json? params,
    Json? data,
    bool putToken = true,
  }) async {
    try {
      return await _dio.delete(
        path,
        queryParameters: params,
        data: data,
        options: Options(extra: {'putToken': putToken}),
      );
    } on DioException catch (e) {
      throw _translate(e);
    }
  }
}

/// A rate-limit rejection already carries text meant for the learner, so it is
/// passed through instead of being flattened into a generic API error.
Object _translate(DioException e) {
  final error = e.error;
  if (error is RateLimitException) return error;
  return ApiException.fromDio(e);
}

class ApiException implements Exception {
  final String? message;

  /// Null when the request never got an answer.
  final int? statusCode;

  /// The server's own text per field — `detail`, `non_field_errors`,
  /// `current_password` and so on — first message of each. Empty when the
  /// body was not a JSON object (an HTML error page, say).
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.statusCode, this.fieldErrors = const {}});

  factory ApiException.fromDio(DioException e) {
    final response = e.response;
    if (response != null) {
      return ApiException(
        'Error ${response.statusCode}: ${response.data}',
        statusCode: response.statusCode,
        fieldErrors: _fieldErrors(response.data),
      );
    } else {
      return ApiException(e.message);
    }
  }

  /// The first thing the server said about what was wrong, or null.
  String? get serverMessage => fieldErrors.values.firstOrNull;

  /// Sign-in with the right password but an address nobody has confirmed yet.
  bool get isEmailNotVerified =>
      statusCode == 401 && fieldErrors['code'] == 'email_not_verified';

  static Map<String, String> _fieldErrors(Object? data) {
    if (data is! Map) return const {};
    final result = <String, String>{};
    for (final entry in data.entries) {
      final value = entry.value;
      final text = switch (value) {
        String() => value,
        List() when value.isNotEmpty => value.first.toString(),
        _ => null,
      };
      if (text != null && text.isNotEmpty) result[entry.key.toString()] = text;
    }
    return result;
  }

  @override
  String toString() => message ?? "Error: no message";
}
