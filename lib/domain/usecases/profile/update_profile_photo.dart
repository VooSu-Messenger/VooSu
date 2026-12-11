import 'dart:typed_data';

import 'package:voosu/domain/entities/user.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';

class UpdateProfilePhoto {
  UpdateProfilePhoto(this._profile);

  final ProfileRepository _profile;

  Future<User> call({
    required Uint8List bytes,
    required String mime,
    String name = '',
  }) {
    return _profile.updatePhoto(bytes: bytes, mime: mime, name: name);
  }
}
