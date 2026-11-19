import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/features/auth/data/auth_repository.dart';
import 'package:edtech/features/auth/models/password_reset_model.dart';
import 'package:edtech/features/auth/models/register_model.dart';
import 'package:edtech/features/auth/models/token_model.dart';
import 'package:edtech/features/auth/ui/bloc/auth_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  setUp(() {
    repository = MockAuthRepository();
  });

  group('Login', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthSuccess] when login succeeds',
      build: () {
        when(() => repository.login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenAnswer((_) async => TokenModel(access: 'a', refresh: 'r'));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Login(email: 'test@test.com', password: '123')),
      expect: () => [isA<AuthLoading>(), isA<AuthSuccess>()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when login fails',
      build: () {
        when(() => repository.login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenThrow(Exception('Invalid credentials'));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Login(email: 'test@test.com', password: 'bad')),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  group('Login with an unconfirmed email', () {
    blocTest<AuthBloc, AuthState>(
      'asks for email verification instead of showing an error',
      build: () {
        when(() => repository.login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenThrow(ApiException(
          'Error 401',
          statusCode: 401,
          fieldErrors: const {
            'detail': 'Email address is not verified.',
            'code': 'email_not_verified',
          },
        ));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Login(email: 'a@b.co', password: 'pw')),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthEmailVerificationRequired>()
            .having((s) => s.email, 'email', 'a@b.co')
            .having((s) => s.fromLogin, 'fromLogin', isTrue),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'a plain wrong password is still an error with the server text',
      build: () {
        when(() => repository.login(
              email: any(named: 'email'),
              password: any(named: 'password'),
            )).thenThrow(ApiException(
          'Error 401',
          statusCode: 401,
          fieldErrors: const {'detail': 'No active account found.'},
        ));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Login(email: 'a@b.co', password: 'bad')),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>()
            .having((s) => s.message, 'message', 'No active account found.'),
      ],
    );
  });

  group('Register', () {
    setUp(() {
      when(() => repository.register(
            email: any(named: 'email'),
            firstName: any(named: 'firstName'),
            lastName: any(named: 'lastName'),
            password: any(named: 'password'),
            phone: any(named: 'phone'),
          )).thenAnswer((_) async => RegisterModel(
            email: 'a@b.co',
            firstName: 'A',
            lastName: 'B',
            phone: '',
          ));
    });

    blocTest<AuthBloc, AuthState>(
      'sends the learner to confirm their email and never tries to log in',
      build: () => AuthBloc(repository),
      act: (bloc) => bloc.add(Register(
        email: 'a@b.co',
        password: 'pw',
        firstName: 'A',
        lastName: 'B',
        phone: '',
      )),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthEmailVerificationRequired>()
            .having((s) => s.email, 'email', 'a@b.co')
            .having((s) => s.fromLogin, 'fromLogin', isFalse),
      ],
      verify: (_) => verifyNever(() => repository.login(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )),
    );

    blocTest<AuthBloc, AuthState>(
      'shows the server message when sign-up is refused',
      build: () {
        when(() => repository.register(
              email: any(named: 'email'),
              firstName: any(named: 'firstName'),
              lastName: any(named: 'lastName'),
              password: any(named: 'password'),
              phone: any(named: 'phone'),
            )).thenThrow(ApiException(
          'Error 400',
          statusCode: 400,
          fieldErrors: const {'email': 'user with this email already exists.'},
        ));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Register(
        email: 'a@b.co',
        password: 'pw',
        firstName: '',
        lastName: '',
        phone: '',
      )),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthError>().having(
          (s) => s.message,
          'message',
          'user with this email already exists.',
        ),
      ],
    );
  });

  group('ResendVerificationEmail', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthVerificationEmailSent] on success',
      build: () {
        when(() => repository.resendVerificationEmail(any()))
            .thenAnswer((_) async {});
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(ResendVerificationEmail(email: 'a@b.co')),
      expect: () => [isA<AuthLoading>(), isA<AuthVerificationEmailSent>()],
      verify: (_) =>
          verify(() => repository.resendVerificationEmail('a@b.co')).called(1),
    );

    blocTest<AuthBloc, AuthState>(
      'emits an error when the request fails',
      build: () {
        when(() => repository.resendVerificationEmail(any()))
            .thenThrow(Exception('offline'));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(ResendVerificationEmail(email: 'a@b.co')),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  group('Logout', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoggedOut] and calls repository.logout',
      build: () {
        when(() => repository.logout()).thenAnswer((_) async {});
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(Logout()),
      expect: () => [isA<AuthLoggedOut>()],
      verify: (_) => verify(() => repository.logout()).called(1),
    );
  });

  group('ForgotPassword', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthPasswordResetSent] with uid and token from response',
      build: () {
        when(() => repository.forgotPassword(any())).thenAnswer(
          (_) async => PasswordResetModel(
            detail: 'sent',
            uid: 'uid-1',
            token: 'token-1',
          ),
        );
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(ForgotPassword(email: 'test@test.com')),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthPasswordResetSent>()
            .having((s) => s.uid, 'uid', 'uid-1')
            .having((s) => s.token, 'token', 'token-1'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthError] when request fails',
      build: () {
        when(() => repository.forgotPassword(any()))
            .thenThrow(Exception('user not found'));
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(ForgotPassword(email: 'unknown@test.com')),
      expect: () => [isA<AuthLoading>(), isA<AuthError>()],
    );
  });

  group('ResetPassword', () {
    blocTest<AuthBloc, AuthState>(
      'emits [AuthLoading, AuthPasswordResetSuccess, AuthInitial] on success',
      build: () {
        when(() => repository.resetPassword(
              uid: any(named: 'uid'),
              token: any(named: 'token'),
              newPassword: any(named: 'newPassword'),
            )).thenAnswer((_) async {});
        return AuthBloc(repository);
      },
      act: (bloc) => bloc.add(
        ResetPassword(uid: 'uid-1', token: 'token-1', newPassword: 'newpass'),
      ),
      expect: () => [
        isA<AuthLoading>(),
        isA<AuthPasswordResetSuccess>(),
        isA<AuthInitial>(),
      ],
    );
  });
}
