import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class GetProfile {
  GetProfile(this._profile);

  final ProfileRepository _profile;

  Future<User> call() => _profile.getProfile();
}
