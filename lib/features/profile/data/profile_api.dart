import 'package:edtech/core/api/api_client.dart';

import '../../../core/utils/types.dart';
import '../models/user_model.dart';

class ProfileApi {
  final ApiClient client;

  ProfileApi(this.client);

  Future<UserModel> fetchProfile() async {
    final response = await client.get("/profile/", putToken: true);
    return UserModel.fromJson(response.data as Json);
  }

  /// The server wants the current password and the literal word DELETE, and
  /// answers 202: the account is deactivated at once and its data is removed in
  /// the background.
  Future<void> deleteAccount({required String currentPassword}) async {
    await client.delete(
      "/delete-account/",
      data: {'current_password': currentPassword, 'confirmation': 'DELETE'},
    );
  }
}
