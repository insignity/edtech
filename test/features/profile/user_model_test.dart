import 'package:edtech/features/profile/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

UserModel user({
  String? firstName,
  String? lastName,
  String? avatar,
  String? avatarUrl,
  String email = 'alex@example.com',
}) => UserModel(
  id: 1,
  email: email,
  firstName: firstName,
  lastName: lastName,
  avatar: avatar,
  avatarUrl: avatarUrl,
);

void main() {
  group('avatarImageUrl', () {
    test('prefers avatar_url, as the backend recommends', () {
      final u = user(
        avatarUrl: 'https://cdn.example.com/a.jpg',
        avatar: 'https://cdn.example.com/old.jpg',
      );

      expect(u.avatarImageUrl, 'https://cdn.example.com/a.jpg');
    });

    test('falls back to avatar when avatar_url is missing or blank', () {
      expect(
        user(avatar: 'https://cdn.example.com/old.jpg').avatarImageUrl,
        'https://cdn.example.com/old.jpg',
      );
      expect(
        user(
          avatarUrl: '   ',
          avatar: 'https://cdn.example.com/old.jpg',
        ).avatarImageUrl,
        'https://cdn.example.com/old.jpg',
      );
    });

    test('is null when there is nothing usable, instead of a broken load', () {
      expect(user().avatarImageUrl, isNull);
      expect(user(avatarUrl: '', avatar: '').avatarImageUrl, isNull);
      // A relative path cannot be fetched without knowing the host.
      expect(user(avatarUrl: '/media/avatars/a.jpg').avatarImageUrl, isNull);
      expect(user(avatarUrl: 'not a url').avatarImageUrl, isNull);
      expect(user(avatarUrl: 'file:///tmp/a.jpg').avatarImageUrl, isNull);
    });

    test('a signed S3 address with a query string is kept whole', () {
      const url = 'https://bucket.s3.amazonaws.com/a.jpg?X-Amz-Signature=abc';

      expect(user(avatarUrl: url).avatarImageUrl, url);
    });
  });

  group('initials and name', () {
    test('first letters of first and last name', () {
      final u = user(firstName: 'alex', lastName: 'Example');

      expect(u.initials, 'AE');
      expect(u.fullName, 'alex Example');
    });

    test('a single name gives a single letter', () {
      expect(user(firstName: 'Alex').initials, 'A');
      expect(user(lastName: 'Example').initials, 'E');
    });

    test('with no name, the email stands in', () {
      final u = user(firstName: ' ', lastName: '');

      expect(u.initials, 'A');
      expect(u.fullName, isEmpty);
    });

    test('a first letter outside Latin stays whole', () {
      expect(user(firstName: 'Ярослав').initials, 'Я');
    });
  });

  test('city is no longer part of the model', () {
    final u = UserModel.fromJson({
      'id': 1,
      'email': 'a@b.co',
      'city': 'London',
    });

    expect(u.email, 'a@b.co');
  });
}
