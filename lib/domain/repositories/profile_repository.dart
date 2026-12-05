import 'package:voosu/domain/entities/user.dart';

abstract class ProfileRepository {
  Future<User> getProfile();

  Future<User> updateProfileName({
    required String firstName,
    required String lastName,
  });

  Future<User> updateUsername(String username);
}
