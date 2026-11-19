part of 'profile_bloc.dart';

abstract class ProfileEvent {}

class FetchProfile extends ProfileEvent {}

class DeleteAccount extends ProfileEvent {
  final String currentPassword;

  DeleteAccount(this.currentPassword);
}
