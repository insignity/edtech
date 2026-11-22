import '../../../../core/utils/types.dart';

class UserModel {
  final int id;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? avatar;
  final String? avatarUrl;

  UserModel({
    required this.id,
    required this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.avatar,
    this.avatarUrl,
  });

  factory UserModel.fromJson(Json json) {
    return UserModel(
      id: json['id'] as int,
      email: json['email'] as String,
      firstName: json['first_name'] as String?,
      lastName: json['last_name'] as String?,
      phone: json['phone'] as String?,
      avatar: json['avatar'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }

  /// The picture to show, or null when there is none worth trying.
  ///
  /// `avatar_url` is the one the backend recommends; `avatar` is the fallback.
  /// An empty string, or anything that is not a full http(s) address, would
  /// only make the image loader fail, so it is treated as no avatar.
  String? get avatarImageUrl {
    for (final candidate in [avatarUrl, avatar]) {
      final url = candidate?.trim();
      if (url == null || url.isEmpty) continue;
      final uri = Uri.tryParse(url);
      if (uri != null && uri.hasAuthority && uri.scheme.startsWith('http')) {
        return url;
      }
    }
    return null;
  }

  /// "AE" for Alex Example, "A" for Alex alone, the first letter of the email
  /// when there is no name at all.
  String get initials {
    String? first(String? name) {
      final trimmed = name?.trim() ?? '';
      // By code point, so an emoji or a non-Latin first letter stays whole.
      return trimmed.isEmpty
          ? null
          : String.fromCharCode(trimmed.runes.first).toUpperCase();
    }

    final letters = [first(firstName), first(lastName)].nonNulls.join();
    return letters.isNotEmpty ? letters : (first(email) ?? '?');
  }

  /// First and last name together, empty when neither is set.
  String get fullName => [
    firstName,
    lastName,
  ].where((part) => part != null && part.trim().isNotEmpty).join(' ');

  @override
  String toString() => 'UserModel(id: $id, email: $email)';
}
