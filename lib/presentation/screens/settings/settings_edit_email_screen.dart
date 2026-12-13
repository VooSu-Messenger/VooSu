import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final _code = TextEditingController();
  SettingsCubit? _cubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cubit ??= context.read<SettingsCubit>();
    _email ??= TextEditingController(text: _cubit!.state.email);
  }

  @override
  void dispose() {
    if (!(_cubit?.isClosed ?? true) && _cubit!.state.emailPending != null) {
      _cubit!.cancelEmailChange();
    }
    _email?.dispose();
    _code.dispose();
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.emailSaved)));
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
        final pending = state.emailPending;
        final awaitingCode = pending != null;
        final secondary = Theme.of(context).colorScheme.onSurfaceVariant;

        return AppScaffold(
          title: l10n.email,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                awaitingCode
                    ? 'Мы отправили код на $pending. Введите его, чтобы подтвердить новый адрес.'
                    : 'Email используется для входа. Укажите новый адрес - мы отправим на него код подтверждения.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: secondary),
              ),
              const SizedBox(height: 16),
              if (!awaitingCode)
                TextField(
                  controller: email,
                  enabled: !state.savingEmail,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: 'Новый email'),
                  onSubmitted: (_) => _request(context),
                )
              else
                TextField(
                  controller: _code,
                  enabled: !state.savingEmail,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Код из письма'),
                  onSubmitted: (_) => _confirm(context),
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
                onPressed: state.savingEmail
                    ? null
                    : () =>
                          awaitingCode ? _confirm(context) : _request(context),
                child: state.savingEmail
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(awaitingCode ? 'Подтвердить' : 'Отправить код'),
              ),
              if (awaitingCode) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: state.savingEmail
                      ? null
                      : () {
                          _code.clear();
                          context.read<SettingsCubit>().cancelEmailChange();
                        },
                  child: const Text('Изменить адрес'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _request(BuildContext context) {
    final email = _email;
    if (email == null) return;
    context.read<SettingsCubit>().requestEmailChange(email.text);
  }

  void _confirm(BuildContext context) {
    context.read<SettingsCubit>().confirmEmailChange(_code.text);
  }
}
