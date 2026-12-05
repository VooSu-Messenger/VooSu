import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class UpdateDisplayName {
  UpdateDisplayName(this._profile);

  final ProfileRepository _profile;

  Future<User> call(String name) => _profile.updateDisplayName(name);
}
