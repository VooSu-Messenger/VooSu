import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/screens/settings/settings_edit_email_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_edit_name_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_edit_username_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_menu_tile.dart';
import 'package:voosu/presentation/screens/settings/settings_photo_sheet.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsAccountScreen extends StatelessWidget {
  const SettingsAccountScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final displayName = '${state.name} ${state.surname}'.trim();
        final username = state.username.trim();

        return AppScaffold(
          title: l10n.accountSection,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SettingsSectionCard(
                children: [
                  SettingsMenuTile(
                    icon: Icons.photo_camera_outlined,
                    title: l10n.changePhoto,
                    trailing: state.uploadingPhoto
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: state.uploadingPhoto
                        ? null
                        : () => showChangePhotoSheet(context),
                  ),
                  SettingsMenuTile(
                    icon: Icons.badge_outlined,
                    title: l10n.nameAndSurname,
                    subtitle: displayName.isEmpty
                        ? l10n.nameVisibilityHint
                        : displayName,
                    onTap: () => _open(context, const SettingsEditNameScreen()),
                  ),
                  SettingsMenuTile(
                    icon: Icons.alternate_email_rounded,
                    title: l10n.username,
                    subtitle: username.isEmpty ? null : '@$username',
                    onTap: () =>
                        _open(context, const SettingsEditUsernameScreen()),
                  ),
                  SettingsMenuTile(
                    icon: Icons.email_outlined,
                    title: l10n.email,
                    subtitle: state.email.isEmpty
                        ? l10n.emailEmpty
                        : state.email,
                    showDivider: false,
                    onTap: () =>
                        _open(context, const SettingsEditEmailScreen()),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
