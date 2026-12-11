import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class ClearProfilePhoto {
  ClearProfilePhoto(this._profile);

  final ProfileRepository _profile;

  Future<User> call() => _profile.clearPhoto();
}
