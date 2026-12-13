import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/presentation/screens/group/group_info_screen.dart';
import 'package:voosu/presentation/screens/peer/peer_profile_screen.dart';

Future<void> showChatInfoModal(
  BuildContext context, {
  required String topicId,
  required String title,
  bool online = false,
  String? photoFileId,
}) {
  final isGroup = topicId.startsWith('grp');
  final size = MediaQuery.sizeOf(context);
  final maxWidth = size.width >= 720 ? 420.0 : size.width - 32;
  final maxHeight = size.height * 0.82;

  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: AppColors.bgList,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: SurfaceTokens.mdRadius),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: maxWidth,
          height: maxHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(dialogContext)
                      .closeButtonTooltip,
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close),
                ),
              ),
              Expanded(
                child: isGroup
                    ? GroupInfoScreen(
                        topicId: topicId,
                        title: title,
                        photoFileId: photoFileId,
                        embedded: true,
                      )
                    : PeerProfileScreen(
                        topicId: topicId,
                        title: title,
                        online: online,
                        photoFileId: photoFileId,
                        embedded: true,
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
