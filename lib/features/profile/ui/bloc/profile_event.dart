part of 'profile_bloc.dart';

abstract class ProfileEvent {}

class FetchProfile extends ProfileEvent {}

/// Pull-to-refresh: re-reads the profile without blanking the screen. Unlike
/// [FetchProfile] it keeps what is shown, so it is for an already-loaded page.
class RefreshProfile extends ProfileEvent {}

/// Sends the image at [path] as the new avatar.
class UploadAvatar extends ProfileEvent {
  final String path;

  UploadAvatar(this.path);
}

class DeleteAccount extends ProfileEvent {
  final String currentPassword;

  DeleteAccount(this.currentPassword);
}
