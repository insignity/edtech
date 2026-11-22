import 'package:dio/dio.dart';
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

  /// Replaces the avatar with the image at [path].
  ///
  /// PATCH rather than PUT: the profile endpoint takes multipart (JSON gets a
  /// 415), and PATCH sends only the field that changes — PUT would also demand
  /// the current email. The answer is the full updated profile.
  Future<UserModel> updateAvatar(String path) async {
    final file = await MultipartFile.fromFile(
      path,
      filename: 'avatar${_extension(path)}',
      contentType: DioMediaType('image', _subtype(path)),
    );
    final response = await client.patch(
      "/profile/",
      data: FormData.fromMap({'avatar': file}),
    );
    return UserModel.fromJson(response.data as Json);
  }

  static String _extension(String path) {
    final dot = path.lastIndexOf('.');
    return dot < 0 ? '.jpg' : path.substring(dot).toLowerCase();
  }

  static String _subtype(String path) => switch (_extension(path)) {
    '.png' => 'png',
    '.webp' => 'webp',
    '.heic' || '.heif' => 'heic',
    _ => 'jpeg',
  };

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
