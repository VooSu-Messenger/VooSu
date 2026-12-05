import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/domain/usecases/auth/request_email_code.dart';
import 'package:voosu/domain/usecases/auth/verify_email_code.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';
import 'package:voosu/presentation/screens/login/auth_cubit.dart';

class LoginShell extends StatelessWidget {
  const LoginShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthCubit(
        connect: getIt<Connect>(),
        watchConnection: getIt<WatchConnection>(),
        requestEmailCode: getIt<RequestEmailCode>(),
        verifyEmailCode: getIt<VerifyEmailCode>(),
      )..connectToServer(),
      child: child,
    );
  }
}
