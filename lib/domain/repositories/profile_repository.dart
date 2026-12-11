import 'dart:typed_data';

import 'package:voosu/domain/entities/user.dart';

abstract class ProfileRepository {
  Future<User> getProfile();

  Future<User> updateProfileName({
    required String name,
    required String surname,
  });

  Future<User> updateUsername(String username);

  Future<User> updatePhoto({
    required Uint8List bytes,
    required String mime,
    String name = '',
  });

  Future<User> clearPhoto();
}
