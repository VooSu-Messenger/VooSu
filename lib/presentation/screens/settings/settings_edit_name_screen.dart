import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class SettingsEditNameScreen extends StatefulWidget {
  const SettingsEditNameScreen({super.key});

  @override
  State<SettingsEditNameScreen> createState() => _SettingsEditNameScreenState();
}

class _SettingsEditNameScreenState extends State<SettingsEditNameScreen> {
  TextEditingController? _name;
  TextEditingController? _surname;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_name == null) {
      final s = context.read<SettingsCubit>().state;
      _name = TextEditingController(text: s.name);
      _surname = TextEditingController(text: s.surname);
    }
  }

  @override
  void dispose() {
    _name?.dispose();
    _surname?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.savedKind != next.savedKind &&
          next.savedKind == SettingsSaveKind.name,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.nameSaved)),
        );
        Navigator.of(context).pop();
      },
      builder: (context, state) {
        final name = _name;
        final surname = _surname;
        if (name == null || surname == null) {
          return const AppScaffold(
            title: '',
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return AppScaffold(
          title: l10n.nameAndSurname,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.nameVisibilityHint,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: name,
                enabled: !state.savingName,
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
                controller: surname,
                enabled: !state.savingName,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.words,
                maxLength: 64,
                decoration: InputDecoration(
                  labelText: l10n.surname,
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
                onPressed: state.savingName ? null : () => _save(context),
                child: state.savingName
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.saveName),
              ),
            ],
          ),
        );
      },
    );
  }

  void _save(BuildContext context) {
    final name = _name;
    final surname = _surname;
    if (name == null || surname == null) return;
    context.read<SettingsCubit>().saveName(name.text, surname.text);
  }
}
