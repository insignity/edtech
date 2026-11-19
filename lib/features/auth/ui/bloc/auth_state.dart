part of 'auth_bloc.dart';

@immutable
sealed class AuthState {}

final class AuthInitial extends AuthState {}

final class AuthLoading extends AuthState {}

final class AuthError extends AuthState {
  final String message;

  AuthError(this.message);
}

final class AuthSuccess extends AuthState {}

/// The account exists but its email is not confirmed yet — after sign-up, or
/// when sign-in is refused for that reason.
final class AuthEmailVerificationRequired extends AuthState {
  final String email;

  /// True when the learner got here by trying to sign in, not by signing up.
  final bool fromLogin;

  AuthEmailVerificationRequired(this.email, {this.fromLogin = false});
}

final class AuthVerificationEmailSent extends AuthState {}

final class AuthLoggedOut extends AuthState {}

final class AuthPasswordResetSent extends AuthState {
  final String uid;
  final String token;

  AuthPasswordResetSent({required this.uid, required this.token});
}

final class AuthPasswordResetSuccess extends AuthState {}
