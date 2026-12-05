import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _username = TextEditingController();

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SettingsCubit>()..load(),
      child: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (prev, next) =>
            (prev.savedKind != next.savedKind &&
                next.savedKind != SettingsSaveKind.none) ||
            (prev.loading && !next.loading && next.error == null),
        listener: (context, state) {
          if (!state.loading && state.error == null) {
            _firstName.text = state.firstName;
            _lastName.text = state.lastName;
            _username.text = state.username;
          }
          if (state.savedKind != SettingsSaveKind.none && mounted) {
            final text = switch (state.savedKind) {
              SettingsSaveKind.name => 'Имя и фамилия сохранены',
              SettingsSaveKind.username => 'Имя пользователя сохранено',
              SettingsSaveKind.none => '',
            };
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(text)));
          }
        },
        builder: (context, state) {
          final busy = state.savingName || state.savingUsername;
          return AppScaffold(
            title: 'Настройки',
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
                              child: const Text('Повторить'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        'Имя и фамилия',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Как вас видят в чатах и поиске',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _firstName,
                        enabled: !busy,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 64,
                        decoration: const InputDecoration(
                          labelText: 'Имя',
                          counterText: '',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _lastName,
                        enabled: !busy,
                        textInputAction: TextInputAction.done,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 64,
                        decoration: const InputDecoration(
                          labelText: 'Фамилия',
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
                            : const Text('Сохранить имя'),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Имя пользователя',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Уникальный логин для поиска: латиница, цифры и _',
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
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          hintText: 'Как вас называть',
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
                            : const Text('Сохранить username'),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  void _saveName(BuildContext context) {
    context.read<SettingsCubit>().saveName(_firstName.text, _lastName.text);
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
