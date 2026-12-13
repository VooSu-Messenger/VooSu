import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/config/feature_flags.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/presentation/screens/settings/settings_account_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/screens/settings/settings_folders_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_menu_tile.dart';
import 'package:voosu/presentation/screens/settings/settings_photo_sheet.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';
import 'package:voosu/presentation/widgets/own_avatar.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _open(BuildContext context, Widget page) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: context.read<SettingsCubit>(),
          child: page,
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.logout),
          content: Text(l10n.logoutConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.logout),
            ),
          ],
        );
      },
    );
    if (ok == true && context.mounted) {
      await context.read<SettingsCubit>().logout();
    }
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wide = AppBreakpoints.isWide(MediaQuery.sizeOf(context).width);
    return BlocProvider(
      create: (_) => getIt<SettingsCubit>()..load(),
      child: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (prev, next) =>
            (!prev.loggedOut && next.loggedOut) ||
            (prev.photoError != next.photoError && next.photoError != null) ||
            (prev.savedKind != next.savedKind &&
                (next.savedKind == SettingsSaveKind.photo ||
                    next.savedKind == SettingsSaveKind.photoRemoved)),
        listener: (context, state) {
          if (state.loggedOut) {
            context.go('/login');
            return;
          }
          final text = state.photoError != null
              ? (state.photoError!.isEmpty
                    ? l10n.photoUploadFailed
                    : state.photoError!)
              : (state.savedKind == SettingsSaveKind.photo
                    ? l10n.photoUpdated
                    : l10n.photoRemoved);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(text)));
        },
        builder: (context, state) {
          final displayName = '${state.name} ${state.surname}'.trim();
          final username = state.username.trim();

          return AppScaffold(
            title: l10n.settings,
            backgroundColor: AppColors.bgChat,
            appBarColor: AppColors.bgChat,
            automaticallyImplyLeading: !wide,
            leading: wide
                ? null
                : IconButton(
                    onPressed: () => _goBack(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
            body: state.loading
                ? const SkeletonList(count: 5)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 28),
                    children: [
                      if (state.error != null) ...[
                        MaterialBanner(
                          content: Text(state.error!),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  context.read<SettingsCubit>().load(),
                              child: Text(l10n.retry),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      SettingsSectionCard(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                            child: Column(
                              children: [
                                _PhotoAvatar(
                                  title: displayName.isEmpty
                                      ? l10n.settings
                                      : displayName,
                                  state: state,
                                  onTap: () => showChangePhotoSheet(context),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  displayName.isEmpty
                                      ? l10n.nameAndSurname
                                      : displayName,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                if (username.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    '@$username',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                                if (state.email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    state.email,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: AppColors.hint),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          SettingsMenuTile(
                            icon: Icons.person_outline_rounded,
                            title: l10n.accountSection,
                            showDivider: FeatureFlags.foldersEnabled,
                            onTap: () =>
                                _open(context, const SettingsAccountScreen()),
                          ),
                          if (FeatureFlags.foldersEnabled)
                            SettingsMenuTile(
                              icon: Icons.folder_outlined,
                              title: l10n.editFolders,
                              showDivider: false,
                              onTap: () =>
                                  _open(context, const SettingsFoldersScreen()),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SettingsSectionCard(
                        children: [
                          SettingsMenuTile(
                            icon: Icons.logout_rounded,
                            title: l10n.logout,
                            destructive: true,
                            showChevron: false,
                            showDivider: false,
                            trailing: state.loggingOut
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : null,
                            onTap: state.loggingOut
                                ? null
                                : () => _confirmLogout(context),
                          ),
                        ],
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _PhotoAvatar extends StatelessWidget {
  const _PhotoAvatar({
    required this.title,
    required this.state,
    required this.onTap,
  });

  static const double _size = 88;

  final String title;
  final SettingsState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final preview = state.photoPreview;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: state.uploadingPhoto ? null : onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (preview != null)
              AvatarPlaceholder(
                title: title,
                size: _size,
                photoFileId: state.photoFileId,
                image: MemoryImage(preview),
              )
            else
              const OwnAvatar(size: _size, showLoading: false),
            if (state.uploadingPhoto)
              Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.45),
                ),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
