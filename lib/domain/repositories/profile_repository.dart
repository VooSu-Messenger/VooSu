import 'package:voosu/domain/entities/user.dart';

abstract class ProfileRepository {
  Future<User> getProfile();

  Future<User> updateProfileName({
    required String name,
    required String surname,
  });

  Future<User> updateUsername(String username);
}
