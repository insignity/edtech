part of 'profile_bloc.dart';

abstract class ProfileState {}

class ProfileInitial extends ProfileState {}

class ProfileLoading extends ProfileState {}

class ProfileError extends ProfileState {
  final String message;

  ProfileError(this.message);
}

class ProfileLoaded extends ProfileState {
  final UserModel user;

  /// A refresh was asked for and failed; [user] is the data from before it.
  final bool refreshFailed;

  /// A new avatar is on its way to the server.
  final bool avatarUploading;

  /// Why the last upload did not go through, in words for the learner.
  final String? avatarError;

  ProfileLoaded(
    this.user, {
    this.refreshFailed = false,
    this.avatarUploading = false,
    this.avatarError,
  });
}

class ProfileDeleting extends ProfileState {}

class ProfileDeleted extends ProfileState {}

class ProfileDeleteError extends ProfileState {
  final String message;

  ProfileDeleteError(this.message);
}
