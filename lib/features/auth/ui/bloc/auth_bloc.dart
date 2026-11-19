import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/features/auth/data/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:meta/meta.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository repository;

  AuthBloc(this.repository) : super(AuthInitial()) {
    on<Login>(_onLogin);
    on<Register>(_onRegister);
    on<Logout>(_onLogout);
    on<ResendVerificationEmail>(_onResendVerificationEmail);
    on<ForgotPassword>(_onForgotPassword);
    on<ResetPassword>(_onResetPassword);
  }

  Future<void> _onLogin(Login event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.login(email: event.email, password: event.password);
      emit(AuthSuccess());
    } on ApiException catch (e) {
      if (e.isEmailNotVerified) {
        emit(AuthEmailVerificationRequired(event.email, fromLogin: true));
      } else {
        emit(AuthError(_messageOf(e)));
      }
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onRegister(Register event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.register(
        email: event.email,
        firstName: event.firstName,
        lastName: event.lastName,
        password: event.password,
        phone: event.phone,
      );
    } on ApiException catch (e) {
      emit(AuthError(_messageOf(e)));
      return;
    } catch (e) {
      emit(AuthError(e.toString()));
      return;
    }

    // The backend issues no session at sign-up: the address has to be
    // confirmed from the email first, so there is nothing to log in with yet.
    emit(AuthEmailVerificationRequired(event.email));
  }

  Future<void> _onResendVerificationEmail(
    ResendVerificationEmail event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await repository.resendVerificationEmail(event.email);
      emit(AuthVerificationEmailSent());
    } on ApiException catch (e) {
      emit(AuthError(_messageOf(e)));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  /// The server's own sentence when it sent one, else the generic text.
  String _messageOf(ApiException e) => e.serverMessage ?? e.toString();

  Future<void> _onLogout(Logout event, Emitter<AuthState> emit) async {
    await repository.logout();
    emit(AuthLoggedOut());
  }

  Future<void> _onForgotPassword(ForgotPassword event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final result = await repository.forgotPassword(event.email);
      emit(AuthPasswordResetSent(uid: result.uid, token: result.token));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onResetPassword(ResetPassword event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.resetPassword(
        uid: event.uid,
        token: event.token,
        newPassword: event.newPassword,
      );
      emit(AuthPasswordResetSuccess());
      emit(AuthInitial());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}
