import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/domain/entities/connection_status.dart';

class LoginAtmosphere extends StatelessWidget {
  const LoginAtmosphere({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF131E29), AppColors.bg, Color(0xFF0B121A)],
        ),
      ),
    );
  }
}

class ConnectionHint extends StatelessWidget {
  const ConnectionHint({super.key, required this.status});

  final ConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ConnectionStatus.connected => ('Готово к входу', AppColors.online),
      ConnectionStatus.connecting => ('Подключение...', AppColors.textSecondary),
      ConnectionStatus.disconnected => ('Нет соединения', AppColors.error),
    };

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: status == ConnectionStatus.connected ? 0.7 : 1,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class LoginScaffold extends StatelessWidget {
  const LoginScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const LoginAtmosphere(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 48, 28, 32),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
