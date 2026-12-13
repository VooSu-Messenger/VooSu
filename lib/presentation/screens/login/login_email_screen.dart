import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/data/push/push_notification_service.dart';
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
    final l10n = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (prev, next) =>
            (!prev.codeSent && next.codeSent) ||
            (prev.userId != next.userId && next.userId != null),
        listener: (context, state) {
          if (state.userId != null) {
            unawaited(getIt<PushNotificationService>().start());
            unawaited(getIt<OwnProfileStore>().refresh());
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
                  l10n.loginOrCreateAccount,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _email,
                  focusNode: _focus,
                  enabled: !state.busy,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: const TextStyle(color: AppColors.text),
                  cursorColor: AppColors.accent,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(labelText: l10n.email),
                  onSubmitted: (_) => _submit(context),
                ),
                if (state.error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    state.error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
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
                ),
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
