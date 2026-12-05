import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class UpdateProfileName {
  UpdateProfileName(this._profile);

  final ProfileRepository _profile;

  Future<User> call({required String firstName, required String lastName}) {
    return _profile.updateProfileName(firstName: firstName, lastName: lastName);
  }
}
