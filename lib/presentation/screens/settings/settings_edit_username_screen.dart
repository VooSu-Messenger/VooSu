import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsEditUsernameScreen extends StatefulWidget {
  const SettingsEditUsernameScreen({super.key});

  @override
  State<SettingsEditUsernameScreen> createState() =>
      _SettingsEditUsernameScreenState();
}

class _SettingsEditUsernameScreenState
    extends State<SettingsEditUsernameScreen> {
  TextEditingController? _username;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _username ??= TextEditingController(
      text: context.read<SettingsCubit>().state.username,
    );
  }

  @override
  void dispose() {
    _username?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.savedKind != next.savedKind &&
          next.savedKind == SettingsSaveKind.username,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.usernameSaved)),
        );
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final username = _username;
        if (username == null) {
          return const AppScaffold(
            title: '',
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return AppScaffold(
          title: l10n.username,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.usernameRulesHint,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: username,
                enabled: !state.savingUsername,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                maxLength: 32,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9_]')),
                  _LowerCaseTextFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: l10n.username,
                  prefixText: '@',
                  counterText: '',
                ),
                onSubmitted: (_) => _save(context),
              ),
              if (state.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: state.savingUsername ? null : () => _save(context),
                child: state.savingUsername
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.saveUsername),
              ),
            ],
          ),
        );
      },
    );
  }

  void _save(BuildContext context) {
    final username = _username;
    if (username == null) return;
    context.read<SettingsCubit>().saveUsername(username.text);
  }
}

class _LowerCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toLowerCase());
  }
}
