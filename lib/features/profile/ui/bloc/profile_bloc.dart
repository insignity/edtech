import 'package:edtech/core/api/api_client.dart';
import 'package:edtech/core/api/rate_limit.dart';
import 'package:edtech/features/profile/data/profile_repository.dart';
import 'package:edtech/features/profile/models/user_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'profile_event.dart';
part 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  final ProfileRepository repository;

  ProfileBloc(this.repository) : super(ProfileInitial()) {
    on<FetchProfile>(_onFetchProfile);
    on<DeleteAccount>(_onDeleteAccount);
  }

  Future<void> _onFetchProfile(
    FetchProfile event,
    Emitter<ProfileState> emit,
  ) async {
    emit(ProfileLoading());
    try {
      final user = await repository.fetchProfile();
      emit(ProfileLoaded(user));
    } catch (e) {
      emit(ProfileError(e.toString()));
    }
  }

  Future<void> _onDeleteAccount(
    DeleteAccount event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = state;
    emit(ProfileDeleting());
    try {
      await repository.deleteAccount(currentPassword: event.currentPassword);
      emit(ProfileDeleted());
    } catch (e) {
      emit(ProfileDeleteError(_deleteErrorMessage(e)));
      // restore profile view so the user isn't stuck on an error state
      if (previous is ProfileLoaded) emit(previous);
    }
  }

  /// Wrong password and wrong confirmation come back as field errors the
  /// learner can act on; anything else gets a plain sentence, never a dump.
  static String _deleteErrorMessage(Object error) {
    if (error is RateLimitException) return error.message;
    if (error is ApiException) {
      final server = error.serverMessage;
      if (server != null) return server;
      if (error.statusCode == null) {
        return 'No answer from the server. Check your connection and try '
            'again.';
      }
    }
    return 'Could not delete the account. Please try again.';
  }
}
