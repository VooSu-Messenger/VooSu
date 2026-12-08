import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/push/push_notification_service.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';
import 'package:voosu/presentation/screens/splash/splash_cubit.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) {
        final cubit = SplashCubit(
          getIt<HasSession>(),
          getIt<LoginToken>(),
          getIt<AuthRepository>(),
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          cubit.bootstrap();
        });
        return cubit;
      },
      child: BlocListener<SplashCubit, SplashState>(
        listenWhen: (prev, next) => prev.status != next.status,
        listener: (context, state) {
          if (state.status == SplashStatus.loading) {
            return;
          }

          if (state.status == SplashStatus.authenticated) {
            unawaited(getIt<PushNotificationService>().start());
            context.go('/home');
          } else {
            context.go('/login');
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.bg,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF131E29), AppColors.bg, Color(0xFF0B121A)],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.appTitle,
                    style: Theme.of(context).textTheme.displaySmall
                        ?.copyWith(color: AppColors.text),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
