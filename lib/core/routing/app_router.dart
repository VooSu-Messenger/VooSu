import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:voosu/core/auth/session_expired_guard.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/theme/breakpoints.dart';
import 'package:voosu/core/update/client_update_gate.dart';
import 'package:voosu/data/data_sources/local/secure_token_storage.dart';
import 'package:voosu/presentation/screens/chats/chats_screen.dart';
import 'package:voosu/presentation/screens/chat/chat_screen.dart';
import 'package:voosu/presentation/screens/group/group_info_screen.dart';
import 'package:voosu/presentation/screens/peer/peer_profile_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_screen.dart';
import 'package:voosu/presentation/screens/login/login_code_screen.dart';
import 'package:voosu/presentation/screens/login/login_email_screen.dart';
import 'package:voosu/presentation/screens/login/login_shell.dart';
import 'package:voosu/presentation/screens/splash/splash_screen.dart';
import 'package:voosu/presentation/screens/update/update_required_screen.dart';
import 'package:voosu/presentation/shell/messenger_shell.dart';

GoRouter? _appRouter;

GoRouter get appRouter => _appRouter ??= _createAppRouter();

GoRouter _createAppRouter() {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: Listenable.merge([
      getIt<SessionExpiredGuard>(),
      getIt<ClientUpdateGate>(),
    ]),
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuthFlow = loc == '/login' || loc.startsWith('/login/');
      final hasToken = getIt<SecureTokenStorage>().hasTokenSync;
      final updateRequired = getIt<ClientUpdateGate>().isRequired;

      if (updateRequired && loc != '/update') {
        return '/update';
      }
      
      if (!updateRequired && loc == '/update') {
        return '/';
      }

      if (loc == '/' || loc == '/update') {
        return null;
      }

      if (!hasToken && !isAuthFlow) {
        return '/login';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/update',
        builder: (context, state) => const UpdateRequiredScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => LoginShell(child: child),
        routes: [
          GoRoute(
            path: '/login',
            builder: (context, state) => const LoginEmailScreen(),
            routes: [
              GoRoute(
                path: 'code',
                builder: (context, state) => const LoginCodeScreen(),
              ),
            ],
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => MessengerShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  if (AppBreakpoints.isWide(constraints.maxWidth)) {
                    return const SizedBox.shrink();
                  }
                  return const ChatsScreen();
                },
              );
            },
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/chat/:id',
            builder: (context, state) {
              final id = Uri.decodeComponent(state.pathParameters['id']!);
              final title = state.uri.queryParameters['title'];
              final decoded = title != null ? Uri.decodeComponent(title) : id;
              return ChatScreen(topicId: id, title: decoded);
            },
            routes: [
              GoRoute(
                path: 'info',
                builder: (context, state) {
                  final id = Uri.decodeComponent(state.pathParameters['id']!);
                  final title = state.uri.queryParameters['title'];
                  return GroupInfoScreen(
                    topicId: id,
                    title: title != null ? Uri.decodeComponent(title) : id,
                  );
                },
              ),
              GoRoute(
                path: 'peer',
                builder: (context, state) {
                  final id = Uri.decodeComponent(state.pathParameters['id']!);
                  final title = state.uri.queryParameters['title'];
                  return PeerProfileScreen(
                    topicId: id,
                    title: title != null ? Uri.decodeComponent(title) : id,
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
