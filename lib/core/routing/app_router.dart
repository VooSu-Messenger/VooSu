import 'package:go_router/go_router.dart';
import 'package:voosu/presentation/screens/chats/chats_screen.dart';
import 'package:voosu/presentation/screens/chat/chat_screen.dart';
import 'package:voosu/presentation/screens/search/search_screen.dart';
import 'package:voosu/presentation/screens/login/login_screen.dart';
import 'package:voosu/presentation/screens/splash/splash_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const ChatsScreen(),
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) => const SearchScreen(),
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
    ),
  ],
);
