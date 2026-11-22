import 'package:dio/dio.dart';
import 'package:edtech/core/services/session/session_events.dart';
import 'package:edtech/core/services/token/token_service.dart';

import '../../utils/my_logger.dart';

class TokenInterceptor implements Interceptor {
  final TokenService tokenService;
  final SessionEvents sessionEvents;

  // A separate bare Dio instance for the refresh call and the retry — no
  // interceptors, so a 401 from /token/refresh/ itself can never loop back in.
  final Dio _refreshDio;

  // The backend rotates the refresh token on every use and blocks the old one,
  // so two refreshes in parallel would have the second one rejected and log
  // the user out. Everyone who needs a refresh waits on this one.
  Future<String?>? _refreshing;

  TokenInterceptor(
    this.tokenService, {
    required String baseUrl,
    required this.sessionEvents,
    Dio? refreshDio,
  }) : _refreshDio =
           refreshDio ??
           Dio(
             BaseOptions(
               baseUrl: baseUrl,
               headers: {'Content-Type': 'application/json'},
             ),
           );

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['putToken'] == true) {
      final token = await tokenService.getAccess();
      // With no token stored, send no header at all: 'Bearer null' is parsed
      // as an invalid token and answered with 401 even on public endpoints.
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    // A 401 on a request that carried no token — login, register — is a verdict
    // on the credentials, not on an expired session. Don't refresh, and don't
    // kick the user to the login screen they are already standing on.
    final sentAuth = err.requestOptions.headers['Authorization'];
    if (err.requestOptions.extra['putToken'] != true || sentAuth == null) {
      handler.next(err);
      return;
    }

    logger.w('401 received — attempting token refresh');

    // A parallel request may have renewed the session while this one was in
    // flight: its token is stale, the stored one is not. Retry without
    // spending another refresh.
    final stored = await tokenService.getAccess();
    final access =
        (stored != null && stored.isNotEmpty && 'Bearer $stored' != sentAuth)
        ? stored
        : await _refreshAccess();

    if (access == null) {
      handler.next(err);
      return;
    }

    final retryOptions = err.requestOptions;
    retryOptions.headers['Authorization'] = 'Bearer $access';
    // An upload's body is a one-shot stream, already spent by the first try.
    final body = retryOptions.data;
    if (body is FormData) retryOptions.data = body.clone();
    try {
      handler.resolve(await _refreshDio.fetch(retryOptions));
    } on DioException catch (e) {
      // The retry's own failure is that request's problem, not the session's.
      handler.next(e);
    }
  }

  Future<String?> _refreshAccess() {
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  /// The new access token, or null when it could not be obtained. The session
  /// is cleared only when the backend rejected the refresh token itself — a
  /// network error or a throttle says nothing about whether it is still good.
  Future<String?> _refresh() async {
    final refreshToken = await tokenService.getRefresh();

    if (refreshToken == null || refreshToken.isEmpty) {
      logger.w('No refresh token — clearing session');
      await _endSession();
      return null;
    }

    try {
      final response = await _refreshDio.post(
        '/token/refresh/',
        data: {'refresh': refreshToken},
      );

      final data = response.data as Map;
      final access = data['access'] as String;
      final rotated = data['refresh'] as String?;

      await tokenService.setAccess(access);
      if (rotated != null && rotated.isNotEmpty) {
        await tokenService.setRefresh(rotated);
      }
      logger.i('Token refreshed successfully');
      return access;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        logger.w('Refresh token rejected — clearing session');
        await _endSession();
      } else {
        logger.w('Token refresh failed (${e.response?.statusCode ?? e.type})');
      }
      return null;
    } catch (e) {
      logger.e('Token refresh returned an unexpected response', error: e);
      return null;
    }
  }

  Future<void> _endSession() async {
    await tokenService.deleteAll();
    sessionEvents.notifyExpired();
  }
}
