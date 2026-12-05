import 'package:flutter/material.dart';
import 'package:voosu/core/routing/app_router.dart';
import 'package:voosu/core/theme/app_theme.dart';

class VooSuApp extends StatelessWidget {
  const VooSuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'VooSu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
    );
  }
}
