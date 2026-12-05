import 'package:flutter/material.dart';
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
  final _name = TextEditingController();
  var _seeded = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<SettingsCubit>()..load(),
      child: BlocConsumer<SettingsCubit, SettingsState>(
        listenWhen: (prev, next) =>
            (!prev.saved && next.saved) ||
            (prev.displayName != next.displayName && !_seeded) ||
            (prev.loading && !next.loading && next.displayName.isNotEmpty),
        listener: (context, state) {
          if (!_seeded && !state.loading) {
            _name.text = state.displayName;
            _seeded = true;
          }
          if (state.saved && mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Имя сохранено')));
          }
        },
        builder: (context, state) {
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
                        'Имя пользователя',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Это имя видно другим в поиске и чатах',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _name,
                        enabled: !state.saving,
                        textInputAction: TextInputAction.done,
                        maxLength: 64,
                        decoration: const InputDecoration(
                          hintText: 'Как вас называть',
                          counterText: '',
                        ),
                        onSubmitted: (value) =>
                            context.read<SettingsCubit>().save(value),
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
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: state.saving
                            ? null
                            : () => context.read<SettingsCubit>().save(
                                _name.text,
                              ),
                        child: state.saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Сохранить'),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
