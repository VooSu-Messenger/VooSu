import 'package:voosu/domain/entities/user.dart';

abstract class ProfileRepository {
  Future<User> getProfile();

  Future<User> updateDisplayName(String name);
}
