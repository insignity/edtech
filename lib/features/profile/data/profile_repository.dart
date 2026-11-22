import 'package:edtech/features/profile/data/profile_api.dart';
import 'package:edtech/features/profile/models/user_model.dart';

import '../../../core/utils/error_handler.dart';
import '../../../core/utils/my_logger.dart';

abstract class ProfileRepository {
  Future<UserModel> fetchProfile();

  /// Uploads [path] as the new avatar and returns the updated profile.
  Future<UserModel> updateAvatar(String path);

  Future<void> deleteAccount({required String currentPassword});
}

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileApi api;

  ProfileRepositoryImpl(this.api);

  @override
  Future<UserModel> fetchProfile() {
    return guard<UserModel>(() async {
      final result = await api.fetchProfile();
      logger.i('-> $result');
      return result;
    });
  }

  @override
  Future<UserModel> updateAvatar(String path) {
    return guard<UserModel>(() async {
      final result = await api.updateAvatar(path);
      logger.i('-> $result');
      return result;
    });
  }

  @override
  Future<void> deleteAccount({required String currentPassword}) {
    return guard<void>(() async {
      await api.deleteAccount(currentPassword: currentPassword);
    });
  }
}
