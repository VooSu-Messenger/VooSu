import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class UpdateProfileName {
  UpdateProfileName(this._profile);

  final ProfileRepository _profile;

  Future<User> call({required String name, required String surname}) {
    return _profile.updateProfileName(name: name, surname: surname);
  }
}
