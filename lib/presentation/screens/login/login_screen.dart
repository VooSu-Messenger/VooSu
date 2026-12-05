import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/domain/entities/connection_status.dart';
import 'package:voosu/domain/usecases/auth/request_email_code.dart';
import 'package:voosu/domain/usecases/auth/verify_email_code.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/disconnect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';
import 'package:voosu/presentation/screens/login/auth_cubit.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(
        config: getIt<AppConfig>(),
        connect: getIt<Connect>(),
        disconnect: getIt<Disconnect>(),
        watchConnection: getIt<WatchConnection>(),
        requestEmailCode: getIt<RequestEmailCode>(),
        verifyEmailCode: getIt<VerifyEmailCode>(),
      )..connectToServer(),
      child: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (prev, next) =>
            (prev.userId != next.userId && next.userId != null) ||
            (prev.pendingEmail != next.pendingEmail && next.pendingEmail != null),
        listener: (context, state) {
          if (state.userId != null) {
            context.go('/home');
          }
          
          final pending = state.pendingEmail;
          if (pending != null && _email.text != pending) {
            _email.text = pending;
          }
        },
        builder: (context, state) {
          return AppScaffold(
            title: state.step == AuthStep.email ? 'Вход' : 'Код из письма',
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('VooSU', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    state.step == AuthStep.email
                        ? 'Введите email - пришлём код для входа или регистрации'
                        : 'Код отправлен на ${state.pendingEmail}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _ConnectionCard(state: state),
                  const SizedBox(height: 24),
                  if (state.step == AuthStep.email) ...[
                    TextField(
                      controller: _email,
                      enabled: !state.busy,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _sendCode(context),
                    ),
                  ] else ...[
                    TextField(
                      controller: _code,
                      enabled: !state.busy,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Код',
                        border: OutlineInputBorder(),
                        hintText: '6 цифр',
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _verify(context),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton(
                          onPressed: state.busy ? null : () => context.read<AuthCubit>().backToEmail(),
                          child: const Text('Другой email'),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: state.busy || state.resendCooldown > 0
                              ? null
                              : () => context.read<AuthCubit>().resendCode(),
                          child: Text(
                            state.resendCooldown > 0
                                ? 'Повтор через ${state.resendCooldown} с'
                                : 'Отправить снова',
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      state.error!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: state.busy || state.status != ConnectionStatus.connected
                        ? null
                        : () => state.step == AuthStep.email ? _sendCode(context) : _verify(context),
                    child: state.busy
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(state.step == AuthStep.email ? 'Получить код' : 'Войти'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: state.busy || state.status == ConnectionStatus.connecting
                            ? null
                            : () => context.read<AuthCubit>().connectToServer(),
                        child: const Text('Подключить'),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton(
                        onPressed: state.busy || state.status == ConnectionStatus.disconnected
                            ? null
                            : () => context.read<AuthCubit>().disconnectFromServer(),
                        child: const Text('Отключить'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _sendCode(BuildContext context) async {
    await context.read<AuthCubit>().sendCode(_email.text);
  }

  Future<void> _verify(BuildContext context) async {
    await context.read<AuthCubit>().verifyCode(_code.text);
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({required this.state});

  final AuthState state;

  Color _statusColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (state.status) {
      ConnectionStatus.connected => scheme.primary,
      ConnectionStatus.connecting => scheme.tertiary,
      ConnectionStatus.disconnected => scheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.circle, size: 12, color: color),
              const SizedBox(width: 8),
              Text(
                state.statusLabel,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _line(context, 'Окружение', state.envName),
          _line(context, 'Сервер', state.serverUrl),
          _line(context, 'API key', state.apiKeyMasked),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          style: Theme.of(context).textTheme.bodyMedium,
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
