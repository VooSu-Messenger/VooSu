import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsEditEmailScreen extends StatefulWidget {
  const SettingsEditEmailScreen({super.key});

  @override
  State<SettingsEditEmailScreen> createState() =>
      _SettingsEditEmailScreenState();
}

class _SettingsEditEmailScreenState extends State<SettingsEditEmailScreen> {
  TextEditingController? _email;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _email ??= TextEditingController(
      text: context.read<SettingsCubit>().state.email,
    );
  }

  @override
  void dispose() {
    _email?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.savedKind != next.savedKind &&
          next.savedKind == SettingsSaveKind.email,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.emailSaved)),
        );
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final email = _email;
        if (email == null) {
          return const AppScaffold(
            title: '',
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return AppScaffold(
          title: l10n.email,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.emailChangeHint,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: email,
                enabled: !state.savingEmail,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: l10n.email),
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
                onPressed: state.savingEmail ? null : () => _save(context),
                child: state.savingEmail
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.saveEmail),
              ),
            ],
          ),
        );
      },
    );
  }

  void _save(BuildContext context) {
    final email = _email;
    if (email == null) return;
    context.read<SettingsCubit>().saveEmail(email.text);
  }
}
