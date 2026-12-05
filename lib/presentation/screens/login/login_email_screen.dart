import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/screens/login/auth_cubit.dart';
import 'package:voosu/presentation/screens/login/login_widgets.dart';

class LoginEmailScreen extends StatefulWidget {
  const LoginEmailScreen({super.key});

  @override
  State<LoginEmailScreen> createState() => _LoginEmailScreenState();
}

class _LoginEmailScreenState extends State<LoginEmailScreen> {
  final _email = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (prev, next) =>
            (!prev.codeSent && next.codeSent) ||
            (prev.userId != next.userId && next.userId != null),
        listener: (context, state) {
          if (state.userId != null) {
            context.go('/home');
            return;
          }
          if (state.codeSent) {
            context.read<AuthCubit>().acknowledgeNavigation();
            context.push('/login/code');
          }
        },
        builder: (context, state) {
          return LoginScaffold(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'VooSu',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: AppColors.text, height: 1.05),
                ),
                const SizedBox(height: 14),
                Text(
                  'Войти или создать аккаунт',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _email,
                  focusNode: _focus,
                  enabled: !state.busy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: const TextStyle(color: AppColors.text),
                  cursorColor: AppColors.accent,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Email'),
                  onSubmitted: (_) => _submit(context),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    state.error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: !state.canSubmit ? null : () => _submit(context),
                  child: state.busy
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Получить код'),
                ),
                const SizedBox(height: 20),
                ConnectionHint(status: state.status),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    await context.read<AuthCubit>().sendCode(_email.text);
  }
}
