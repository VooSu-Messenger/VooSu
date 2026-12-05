import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';
import 'package:voosu/presentation/screens/splash/splash_cubit.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SplashCubit(getIt<HasSession>(), getIt<LoginToken>())..bootstrap(),
      child: BlocListener<SplashCubit, SplashState>(
        listener: (context, state) {
          if (state.status == SplashStatus.loading) {
            return;
          }

          if (state.status == SplashStatus.authenticated) {
            context.go('/home');
          } else {
            context.go('/login');
          }
        },
        child: Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('VooSU', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  'env: ${getIt<AppConfig>().envName}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
