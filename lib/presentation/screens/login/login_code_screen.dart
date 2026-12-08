import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/push/push_notification_service.dart';
import 'package:voosu/presentation/screens/login/auth_cubit.dart';
import 'package:voosu/presentation/screens/login/login_widgets.dart';

class LoginCodeScreen extends StatefulWidget {
  const LoginCodeScreen({super.key});

  @override
  State<LoginCodeScreen> createState() => _LoginCodeScreenState();
}

class _LoginCodeScreenState extends State<LoginCodeScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final email = context.read<AuthCubit>().state.pendingEmail;
      if (email == null || email.isEmpty) {
        context.go('/login');
        return;
      }
      _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (prev, next) =>
            prev.userId != next.userId && next.userId != null,
        listener: (context, state) {
          if (state.userId != null) {
            unawaited(getIt<PushNotificationService>().start());
            context.go('/home');
          }
        },
        builder: (context, state) {
          final email = state.pendingEmail ?? '';
          return LoginScaffold(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.appTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall
                      ?.copyWith(color: AppColors.text, height: 1.05),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.codeSentTo(email),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: AppColors.textSecondary, height: 1.35),
                ),
                const SizedBox(height: 40),
                TextField(
                  controller: _code,
                  focusNode: _focus,
                  enabled: !state.busy,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: AppColors.text),
                  cursorColor: AppColors.accent,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(8),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.code,
                    hintText: l10n.codeHint,
                  ),
                  onSubmitted: (_) => _submit(context),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton(
                      onPressed: state.busy ? null : () => _back(context),
                      child: Text(l10n.cancel),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: state.busy || state.resendCooldown > 0
                          ? null
                          : () => context.read<AuthCubit>().resendCode(),
                      child: Text(
                        state.resendCooldown > 0
                            ? l10n.resendIn(state.resendCooldown)
                            : l10n.resendAgain,
                      ),
                    ),
                  ],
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
                      : Text(l10n.signIn),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    await context.read<AuthCubit>().verifyCode(_code.text);
  }

  void _back(BuildContext context) {
    context.read<AuthCubit>().resetToEmail();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }
}
