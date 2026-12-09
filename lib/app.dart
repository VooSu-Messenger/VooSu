import 'package:flutter/material.dart';
import 'package:voosu/core/desktop/desktop_window.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/routing/app_router.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/presentation/widgets/desktop/desktop_title_bar.dart';

class VooSuApp extends StatelessWidget {
  const VooSuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: const Locale('ru'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: appRouter,
      builder: (context, child) {
        final content = ColoredBox(
          color: AppColors.bgRail,
          child: child ?? const SizedBox.shrink(),
        );
        if (!isDesktopShell) return content;
        return DesktopAppFrame(child: content);
      },
    );
  }
}
