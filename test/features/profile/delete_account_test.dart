import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/core/api/interceptors/http_log_interceptor.dart';
import 'package:edtech/core/api/rate_limit.dart';
import 'package:edtech/features/profile/data/profile_api.dart';
import 'package:edtech/features/profile/data/profile_repository.dart';
import 'package:edtech/features/profile/ui/bloc/profile_bloc.dart';
import 'package:edtech/features/profile/ui/widgets/delete_account_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApiClient extends Mock implements ApiClient {}

class _MockRepository extends Mock implements ProfileRepository {}

Response _accepted() => Response(
  requestOptions: RequestOptions(path: '/delete-account/'),
  statusCode: 202,
  data: {'detail': 'Account deletion has been scheduled.'},
);

class _RecordingAdapter implements HttpClientAdapter {
  RequestOptions? seen;
  String? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seen = options;
    return ResponseBody.fromString(
      '{"detail":"Account deletion has been scheduled."}',
      202,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  group('ProfileApi', () {
    test(
      'sends the password and the literal DELETE to DELETE /delete-account/',
      () async {
        final client = _MockApiClient();
        when(
          () => client.delete(any(), data: any(named: 'data')),
        ).thenAnswer((_) async => _accepted());

        await ProfileApi(client).deleteAccount(currentPassword: 'hunter2');

        verify(
          () => client.delete(
            '/delete-account/',
            data: {'current_password': 'hunter2', 'confirmation': 'DELETE'},
          ),
        ).called(1);
      },
    );
  });

  group('HttpLogInterceptor', () {
    test('never prints the password of a delete-account request', () async {
      final logs = <String>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
      addTearDown(() => debugPrint = original);

      final adapter = _RecordingAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter
        ..interceptors.add(HttpLogInterceptor());

      await dio.delete(
        '/delete-account/',
        data: {'current_password': 'hunter2', 'confirmation': 'DELETE'},
      );

      final printed = logs.join('\n');
      expect(printed, contains('DELETE /delete-account/'));
      expect(printed, contains('DELETE'));
      expect(printed, isNot(contains('hunter2')));
      expect(printed, contains('***'));
      // ...while the real request still carried it.
      expect(adapter.seen!.data, containsPair('current_password', 'hunter2'));
    });
  });

  group('ApiException', () {
    DioException failure(Object? data, {int status = 400}) => DioException(
      requestOptions: RequestOptions(path: '/x/'),
      response: Response(
        requestOptions: RequestOptions(path: '/x/'),
        statusCode: status,
        data: data,
      ),
    );

    test('keeps the first message per field', () {
      final e = ApiException.fromDio(
        failure({
          'current_password': ['Current password is incorrect.', 'second'],
        }),
      );

      expect(e.statusCode, 400);
      expect(e.serverMessage, 'Current password is incorrect.');
      expect(
        e.fieldErrors['current_password'],
        'Current password is incorrect.',
      );
    });

    test('reads a plain detail string', () {
      final e = ApiException.fromDio(
        failure({'detail': 'Not found.'}, status: 404),
      );

      expect(e.serverMessage, 'Not found.');
    });

    test('an HTML error page has no server message', () {
      final e = ApiException.fromDio(failure('<html>502</html>', status: 502));

      expect(e.serverMessage, isNull);
      expect(e.statusCode, 502);
    });
  });

  group('ProfileBloc DeleteAccount', () {
    late _MockRepository repository;

    setUp(() => repository = _MockRepository());

    blocTest<ProfileBloc, ProfileState>(
      'emits [Deleting, Deleted] and passes the password on',
      build: () {
        when(
          () => repository.deleteAccount(
            currentPassword: any(named: 'currentPassword'),
          ),
        ).thenAnswer((_) async {});
        return ProfileBloc(repository);
      },
      act: (bloc) => bloc.add(DeleteAccount('hunter2')),
      expect: () => [isA<ProfileDeleting>(), isA<ProfileDeleted>()],
      verify: (_) => verify(
        () => repository.deleteAccount(currentPassword: 'hunter2'),
      ).called(1),
    );

    blocTest<ProfileBloc, ProfileState>(
      'a wrong password surfaces the server\'s own sentence',
      build: () {
        when(
          () => repository.deleteAccount(
            currentPassword: any(named: 'currentPassword'),
          ),
        ).thenThrow(
          ApiException(
            'Error 400: ...',
            statusCode: 400,
            fieldErrors: {'current_password': 'Current password is incorrect.'},
          ),
        );
        return ProfileBloc(repository);
      },
      act: (bloc) => bloc.add(DeleteAccount('nope')),
      expect: () => [
        isA<ProfileDeleting>(),
        isA<ProfileDeleteError>().having(
          (s) => s.message,
          'message',
          'Current password is incorrect.',
        ),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'no answer from the server is explained, not reported as deleted',
      build: () {
        when(
          () => repository.deleteAccount(
            currentPassword: any(named: 'currentPassword'),
          ),
        ).thenThrow(ApiException('connection error'));
        return ProfileBloc(repository);
      },
      act: (bloc) => bloc.add(DeleteAccount('hunter2')),
      expect: () => [
        isA<ProfileDeleting>(),
        isA<ProfileDeleteError>().having(
          (s) => s.message,
          'message',
          contains('No answer from the server'),
        ),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'a throttle shows the wait, not an error dump',
      build: () {
        when(
          () => repository.deleteAccount(
            currentPassword: any(named: 'currentPassword'),
          ),
        ).thenThrow(const RateLimitException(Duration(seconds: 30)));
        return ProfileBloc(repository);
      },
      act: (bloc) => bloc.add(DeleteAccount('hunter2')),
      expect: () => [
        isA<ProfileDeleting>(),
        isA<ProfileDeleteError>().having(
          (s) => s.message,
          'message',
          contains('30 seconds'),
        ),
      ],
    );
  });

  group('DeleteAccountDialog', () {
    late _MockRepository repository;
    late ProfileBloc bloc;

    setUp(() {
      repository = _MockRepository();
      bloc = ProfileBloc(repository);
    });

    tearDown(() => bloc.close());

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => const DeleteAccountDialog(),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder deleteButton() =>
        find.widgetWithText(FilledButton, 'Delete Forever');

    bool enabled(WidgetTester tester) =>
        tester.widget<FilledButton>(deleteButton()).onPressed != null;

    // The bloc's async work runs on the real clock, outside the widget
    // tester's fake one, so give it a moment before pumping the result in.
    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('needs both the password and the exact word DELETE', (
      tester,
    ) async {
      await open(tester);
      expect(enabled(tester), isFalse);

      await tester.enterText(
        find.byKey(const Key('delete_password')),
        'hunter2',
      );
      await tester.pump();
      expect(enabled(tester), isFalse, reason: 'confirmation still empty');

      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'delete',
      );
      await tester.pump();
      expect(enabled(tester), isFalse, reason: 'lowercase is not DELETE');

      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'DELET',
      );
      await tester.pump();
      expect(enabled(tester), isFalse);

      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'DELETE',
      );
      await tester.pump();
      expect(enabled(tester), isTrue);
    });

    testWidgets('DELETE alone is not enough without the password', (
      tester,
    ) async {
      await open(tester);

      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'DELETE',
      );
      await tester.pump();

      expect(enabled(tester), isFalse);
    });

    testWidgets('the password field is hidden by default and can be revealed', (
      tester,
    ) async {
      await open(tester);

      TextField password() =>
          tester.widget<TextField>(find.byKey(const Key('delete_password')));
      expect(password().obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(password().obscureText, isFalse);
    });

    testWidgets('a wrong password shows inline and keeps the dialog open', (
      tester,
    ) async {
      when(
        () => repository.deleteAccount(
          currentPassword: any(named: 'currentPassword'),
        ),
      ).thenThrow(
        ApiException(
          'Error 400',
          statusCode: 400,
          fieldErrors: {'current_password': 'Current password is incorrect.'},
        ),
      );
      await open(tester);

      await tester.enterText(find.byKey(const Key('delete_password')), 'wrong');
      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'DELETE',
      );
      await tester.pump();
      await tester.tap(deleteButton());
      await tester.pump();
      await settle(tester);

      expect(find.byType(DeleteAccountDialog), findsOneWidget);
      expect(find.text('Current password is incorrect.'), findsOneWidget);
      // Fields are usable again for a second try.
      expect(enabled(tester), isTrue);
      verify(
        () => repository.deleteAccount(currentPassword: 'wrong'),
      ).called(1);
    });

    testWidgets('success closes the dialog', (tester) async {
      when(
        () => repository.deleteAccount(
          currentPassword: any(named: 'currentPassword'),
        ),
      ).thenAnswer((_) async {});
      await open(tester);

      await tester.enterText(
        find.byKey(const Key('delete_password')),
        'hunter2',
      );
      await tester.enterText(
        find.byKey(const Key('delete_confirmation')),
        'DELETE',
      );
      await tester.pump();
      await tester.tap(deleteButton());
      await tester.pump();
      await settle(tester);

      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(bloc.state, isA<ProfileDeleted>());
    });

    testWidgets('Cancel closes it without calling the server', (tester) async {
      await open(tester);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(DeleteAccountDialog), findsNothing);
      verifyNever(
        () => repository.deleteAccount(
          currentPassword: any(named: 'currentPassword'),
        ),
      );
    });
  });
}
