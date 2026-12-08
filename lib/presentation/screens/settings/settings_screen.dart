import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _name = TextEditingController();
  final _surname = TextEditingController();
  final _username = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _surname.dispose();
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => getIt<SettingsCubit>()..load(),
      child: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (prev, next) =>
            (prev.savedKind != next.savedKind &&
                next.savedKind != SettingsSaveKind.none) ||
            (prev.loading && !next.loading && next.error == null),
        listener: (context, state) {
          if (!state.loading && state.error == null) {
            _name.text = state.name;
            _surname.text = state.surname;
            _username.text = state.username;
          }
          if (state.savedKind != SettingsSaveKind.none && mounted) {
            final text = switch (state.savedKind) {
              SettingsSaveKind.name => l10n.nameSaved,
              SettingsSaveKind.username => l10n.usernameSaved,
              SettingsSaveKind.none => '',
            };
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(text)));
          }
        },
        builder: (context, state) {
          final busy = state.savingName || state.savingUsername;
          return AppScaffold(
            title: l10n.settings,
            body: state.loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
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
                      if (state.email.isNotEmpty) ...[
                        Text(
                          l10n.email,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.email,
                            border: const OutlineInputBorder(),
                            enabled: false,
                          ),
                          child: Text(state.email),
                        ),
                        const SizedBox(height: 32),
                      ],
                      Text(
                        l10n.nameAndSurname,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.nameVisibilityHint,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        enabled: !busy,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 64,
                        decoration: InputDecoration(
                          labelText: l10n.name,
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _surname,
                        enabled: !busy,
                        textInputAction: TextInputAction.done,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 64,
                        decoration: InputDecoration(
                          labelText: l10n.surname,
                          counterText: '',
                        ),
                        onSubmitted: (_) => _saveName(context),
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: busy ? null : () => _saveName(context),
                        child: state.savingName
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.saveName),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        l10n.usernameSection,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.usernameRulesHint,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _username,
                        enabled: !busy,
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        maxLength: 32,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[a-zA-Z0-9_]'),
                          ),
                          _LowerCaseTextFormatter(),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.username,
                          hintText: l10n.usernameFieldHint,
                          prefixText: '@',
                          counterText: '',
                        ),
                        onSubmitted: (_) => _saveUsername(context),
                      ),
                      if (state.userId != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          state.userId!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: busy ? null : () => _saveUsername(context),
                        child: state.savingUsername
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l10n.saveUsername),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  void _saveName(BuildContext context) {
    context.read<SettingsCubit>().saveName(_name.text, _surname.text);
  }

  void _saveUsername(BuildContext context) {
    context.read<SettingsCubit>().saveUsername(_username.text);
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
