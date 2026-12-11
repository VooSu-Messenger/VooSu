import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';

bool get _cameraAvailable => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

Future<void> showChangePhotoSheet(BuildContext context) {
  final cubit = context.read<SettingsCubit>();
  final l10n = context.l10n;
  final hasPhoto = cubit.state.photoFileId != null;

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      void pick(ImageSource source) {
        Navigator.of(sheetContext).pop();
        cubit.changePhoto(source: source);
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.changePhoto),
              onTap: () => pick(ImageSource.gallery),
            ),
            if (_cameraAvailable)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.takePhoto),
                onTap: () => pick(ImageSource.camera),
              ),
            if (hasPhoto)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(sheetContext).colorScheme.error,
                ),
                title: Text(
                  l10n.removePhoto,
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  cubit.removePhoto();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close_rounded),
              title: Text(l10n.cancel),
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      );
    },
  );
}
