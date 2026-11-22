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
    on<RefreshProfile>(_onRefreshProfile);
    on<UploadAvatar>(_onUploadAvatar);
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

  Future<void> _onRefreshProfile(
    RefreshProfile event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = state;
    // Nothing on screen to keep, so this is just a first load.
    if (previous is! ProfileLoaded) {
      add(FetchProfile());
      return;
    }
    try {
      emit(ProfileLoaded(await repository.fetchProfile()));
    } catch (_) {
      // Stale beats blank: keep the profile and say the refresh did not work.
      emit(ProfileLoaded(previous.user, refreshFailed: true));
    }
  }

  Future<void> _onUploadAvatar(
    UploadAvatar event,
    Emitter<ProfileState> emit,
  ) async {
    final previous = state;
    // Nothing to attach a picture to, or one is already on its way.
    if (previous is! ProfileLoaded || previous.avatarUploading) return;

    emit(ProfileLoaded(previous.user, avatarUploading: true));
    try {
      emit(ProfileLoaded(await repository.updateAvatar(event.path)));
    } catch (e) {
      emit(ProfileLoaded(previous.user, avatarError: _avatarErrorMessage(e)));
    }
  }

  /// What went wrong with an upload, as a sentence the learner can act on.
  static String _avatarErrorMessage(Object error) {
    if (error is RateLimitException) return error.message;
    if (error is ApiException) {
      switch (error.statusCode) {
        case null:
          return 'No answer from the server. Check your connection and try '
              'again.';
        case 413:
          return 'That photo is too large. Try a smaller one.';
        case 415:
          return "That kind of file isn't supported. Pick a regular photo.";
        case 400:
          return error.fieldErrors['avatar'] ??
              "The server couldn't accept that photo.";
      }
    }
    return "Couldn't update your photo. Please try again.";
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
