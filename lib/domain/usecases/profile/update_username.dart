import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class UpdateUsername {
  UpdateUsername(this._profile);

  final ProfileRepository _profile;

  Future<User> call(String username) => _profile.updateUsername(username);
}
