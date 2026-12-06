import 'package:go_router/go_router.dart';
import 'package:voosu/presentation/screens/chats/chats_screen.dart';
import 'package:voosu/presentation/screens/chat/chat_screen.dart';
import 'package:voosu/presentation/screens/group/group_info_screen.dart';
import 'package:voosu/presentation/screens/search/search_screen.dart';
import 'package:voosu/presentation/screens/settings/settings_screen.dart';
import 'package:voosu/presentation/screens/login/login_code_screen.dart';
import 'package:voosu/presentation/screens/login/login_email_screen.dart';
import 'package:voosu/presentation/screens/login/login_shell.dart';
import 'package:voosu/presentation/screens/splash/splash_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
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
    GoRoute(path: '/home', builder: (context, state) => const ChatsScreen()),
    GoRoute(path: '/search', builder: (context, state) => const SearchScreen()),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/chat/:id',
      builder: (context, state) {
        final id = Uri.decodeComponent(state.pathParameters['id']!);
        final title = state.uri.queryParameters['title'];
        return ChatScreen(
          topicId: id,
          title: title != null ? Uri.decodeComponent(title) : id,
        );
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
      ],
    ),
  ],
);
