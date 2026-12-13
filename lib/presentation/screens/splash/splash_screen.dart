import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/data/push/push_notification_service.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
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
          getIt<Connect>(),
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

          if (state.status == SplashStatus.updateRequired) {
            context.go('/update');
            return;
          }
          
          if (state.status == SplashStatus.authenticated) {
            unawaited(getIt<PushNotificationService>().start());
            unawaited(getIt<OwnProfileStore>().refresh());
            context.go('/home');
          } else {
            context.go('/login');
          }
        },
        child: Scaffold(
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.bgRail, AppColors.bgChat],
              ),
            ),
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 14),
                    child: child,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.appTitle,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const SizedBox(
                      width: 26,
                      height: 26,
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
      ),
    );
  }
}
