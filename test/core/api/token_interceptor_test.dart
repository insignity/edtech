import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:edtech/core/api/interceptors/token_interceptor.dart';
import 'package:edtech/core/services/session/session_events.dart';
import 'package:edtech/core/services/token/token_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryTokenService implements TokenService {
  String? access;
  String? refresh;

  _MemoryTokenService({this.access, this.refresh});

  @override
  Future<String?> getAccess() async => access;
  @override
  Future setAccess(String value) async => access = value;
  @override
  Future deleteAccess() async => access = null;
  @override
  Future<bool> hasAccessToken() async => access != null && access!.isNotEmpty;
  @override
  Future<bool> hasValidSession() async => access != null || refresh != null;
  @override
  Future<String?> getRefresh() async => refresh;
  @override
  Future setRefresh(String value) async => refresh = value;
  @override
  Future deleteRefresh() async => refresh = null;
  @override
  Future deleteAll() async {
    access = null;
    refresh = null;
  }
}

/// A backend that accepts only the access token it has most recently issued,
/// and rotates the refresh token on every refresh like the real one.
class _FakeBackend implements HttpClientAdapter {
  String validAccess = 'access-2';
  String validRefresh = 'refresh-1';
  int refreshCalls = 0;
  int protectedStatus = 0; // when non-zero, forces this status on /protected/
  int refreshStatus = 200;
  bool refreshNetworkError = false;

  static const _json = {
    Headers.contentTypeHeader: ['application/json'],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/token/refresh/') {
      refreshCalls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (refreshNetworkError) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      final sent = (options.data as Map)['refresh'];
      if (refreshStatus != 200 || sent != validRefresh) {
        return ResponseBody.fromString(
          '{"detail":"nope"}',
          refreshStatus == 200 ? 401 : refreshStatus,
          headers: _json,
        );
      }
      validRefresh = 'refresh-${refreshCalls + 1}';
      return ResponseBody.fromString(
        '{"access":"$validAccess","refresh":"$validRefresh"}',
        200,
        headers: _json,
      );
    }

    if (protectedStatus != 0) {
      return ResponseBody.fromString('{}', protectedStatus, headers: _json);
    }
    final ok = options.headers['Authorization'] == 'Bearer $validAccess';
    return ResponseBody.fromString(
      ok ? '{"ok":true}' : '{"detail":"expired"}',
      ok ? 200 : 401,
      headers: _json,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _FakeBackend backend;
  late _MemoryTokenService tokens;
  late SessionEvents session;
  late int expiredEvents;
  late Dio dio;

  setUp(() {
    backend = _FakeBackend();
    tokens = _MemoryTokenService(access: 'access-1', refresh: 'refresh-1');
    session = SessionEvents();
    expiredEvents = 0;
    session.onExpired.listen((_) => expiredEvents++);

    final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
      ..httpClientAdapter = backend;
    dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
      ..httpClientAdapter = backend
      ..interceptors.add(
        TokenInterceptor(
          tokens,
          baseUrl: 'https://api.example.com',
          sessionEvents: session,
          refreshDio: refreshDio,
        ),
      );
  });

  Future<Response> call() =>
      dio.get('/protected/', options: Options(extra: {'putToken': true}));

  test(
    'refreshes on 401, saves BOTH new tokens and retries the request',
    () async {
      final response = await call();
      await Future<void>.delayed(Duration.zero);

      expect(response.statusCode, 200);
      expect(tokens.access, 'access-2');
      expect(tokens.refresh, 'refresh-2');
      expect(backend.refreshCalls, 1);
      expect(expiredEvents, 0);
    },
  );

  test(
    'a second expiry later still works — the rotated refresh was kept',
    () async {
      await call();

      backend.validAccess = 'access-3';
      final response = await call();
      await Future<void>.delayed(Duration.zero);

      expect(response.statusCode, 200);
      expect(tokens.refresh, 'refresh-3');
      expect(backend.refreshCalls, 2);
      expect(expiredEvents, 0);
    },
  );

  test(
    'an upload is retried with a fresh body, not the one already sent',
    () async {
      // A FormData can be sent once; reusing it would throw before the retry.
      final form = FormData.fromMap({
        'avatar': MultipartFile.fromBytes([1, 2, 3], filename: 'avatar.jpg'),
      });

      final response = await dio.patch(
        '/protected/',
        data: form,
        options: Options(extra: {'putToken': true}),
      );

      expect(response.statusCode, 200);
      expect(backend.refreshCalls, 1);
    },
  );

  test('parallel 401s share a single refresh', () async {
    final results = await Future.wait([call(), call(), call()]);
    await Future<void>.delayed(Duration.zero);

    expect(results.map((r) => r.statusCode), everyElement(200));
    expect(backend.refreshCalls, 1);
    expect(expiredEvents, 0);
  });

  test('a rejected refresh token ends the session', () async {
    backend.validRefresh = 'something-else';

    await expectLater(call(), throwsA(isA<DioException>()));
    await Future<void>.delayed(Duration.zero);

    expect(tokens.access, isNull);
    expect(tokens.refresh, isNull);
    expect(expiredEvents, 1);
  });

  test('a network failure during refresh keeps the session', () async {
    backend.refreshNetworkError = true;

    await expectLater(call(), throwsA(isA<DioException>()));
    await Future<void>.delayed(Duration.zero);

    expect(tokens.access, 'access-1');
    expect(tokens.refresh, 'refresh-1');
    expect(expiredEvents, 0);
  });

  test('a throttled refresh (429) keeps the session', () async {
    backend.refreshStatus = 429;

    await expectLater(call(), throwsA(isA<DioException>()));
    await Future<void>.delayed(Duration.zero);

    expect(tokens.refresh, 'refresh-1');
    expect(expiredEvents, 0);
  });

  test(
    'a retry that fails for its own reason does not log the user out',
    () async {
      // Refresh succeeds, but the retried call then hits a server error.
      final failing = _RetryFails(backend);
      final refreshDio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = failing;
      final d = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = failing
        ..interceptors.add(
          TokenInterceptor(
            tokens,
            baseUrl: 'https://api.example.com',
            sessionEvents: session,
            refreshDio: refreshDio,
          ),
        );

      await expectLater(
        d.get('/protected/', options: Options(extra: {'putToken': true})),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'status',
            500,
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(tokens.access, 'access-2');
      expect(tokens.refresh, 'refresh-2');
      expect(expiredEvents, 0);
    },
  );

  test('a 401 on a request that carried no token never refreshes', () async {
    await expectLater(
      dio.get('/protected/', options: Options(extra: {'putToken': false})),
      throwsA(isA<DioException>()),
    );

    expect(backend.refreshCalls, 0);
    expect(expiredEvents, 0);
  });
}

/// Real behaviour until the first retry: first protected call is a 401, the
/// refresh works, and the call after it answers 500.
class _RetryFails implements HttpClientAdapter {
  final _FakeBackend inner;
  int protectedCalls = 0;

  _RetryFails(this.inner);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    if (options.path == '/protected/') {
      protectedCalls++;
      if (protectedCalls > 1) {
        return Future.value(
          ResponseBody.fromString('{}', 500, headers: _FakeBackend._json),
        );
      }
    }
    return inner.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) {}
}
