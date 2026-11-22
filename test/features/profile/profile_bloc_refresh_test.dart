import 'package:bloc_test/bloc_test.dart';
import 'package:edtech/features/profile/data/profile_repository.dart';
import 'package:edtech/features/profile/models/user_model.dart';
import 'package:edtech/features/profile/ui/bloc/profile_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProfileRepository extends Mock implements ProfileRepository {}

UserModel _user(String name) =>
    UserModel(id: 1, email: 'a@b.co', firstName: name);

void main() {
  late MockProfileRepository repository;

  setUp(() => repository = MockProfileRepository());

  blocTest<ProfileBloc, ProfileState>(
    'a refresh swaps in the new profile without a loading flash',
    build: () {
      when(
        () => repository.fetchProfile(),
      ).thenAnswer((_) async => _user('New'));
      return ProfileBloc(repository);
    },
    seed: () => ProfileLoaded(_user('Old')),
    act: (bloc) => bloc.add(RefreshProfile()),
    expect: () => [
      isA<ProfileLoaded>()
          .having((s) => s.user.firstName, 'name', 'New')
          .having((s) => s.refreshFailed, 'failed', isFalse),
    ],
  );

  blocTest<ProfileBloc, ProfileState>(
    'a failed refresh keeps the old profile and says so',
    build: () {
      when(() => repository.fetchProfile()).thenThrow(Exception('offline'));
      return ProfileBloc(repository);
    },
    seed: () => ProfileLoaded(_user('Old')),
    act: (bloc) => bloc.add(RefreshProfile()),
    expect: () => [
      isA<ProfileLoaded>()
          .having((s) => s.user.firstName, 'name', 'Old')
          .having((s) => s.refreshFailed, 'failed', isTrue),
    ],
  );

  blocTest<ProfileBloc, ProfileState>(
    'with nothing loaded yet, a refresh is an ordinary first load',
    build: () {
      when(() => repository.fetchProfile()).thenAnswer((_) async => _user('A'));
      return ProfileBloc(repository);
    },
    act: (bloc) => bloc.add(RefreshProfile()),
    expect: () => [isA<ProfileLoading>(), isA<ProfileLoaded>()],
  );

  blocTest<ProfileBloc, ProfileState>(
    'a normal fetch still clears the screen first, so a previous '
    "account's profile never shows",
    build: () {
      when(() => repository.fetchProfile()).thenAnswer((_) async => _user('B'));
      return ProfileBloc(repository);
    },
    seed: () => ProfileLoaded(_user('Previous account')),
    act: (bloc) => bloc.add(FetchProfile()),
    expect: () => [isA<ProfileLoading>(), isA<ProfileLoaded>()],
  );
}
