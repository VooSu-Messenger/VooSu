import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<Directory> localDataRoot() async {
  if (kIsWeb) {
    throw UnsupportedError('localDataRoot is native-only');
  }

  final base = await getApplicationSupportDirectory();
  final dir = Directory(p.join(base.path, 'voosu'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }

  return dir;
}

Future<Directory> localDatabaseDirectory() async {
  final root = await localDataRoot();
  final dir = Directory(p.join(root.path, 'db'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }

  return dir;
}

Future<Directory> localAvatarDirectory() async {
  final root = await localDataRoot();
  final dir = Directory(p.join(root.path, 'avatars'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }

  return dir;
}

Future<Directory> localMediaDirectory() async {
  final root = await localDataRoot();
  final dir = Directory(p.join(root.path, 'media'));
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }

  return dir;
}
