import 'package:flutter/material.dart';
import 'package:voosu/core/theme/app_theme.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions,
    this.leading,
    this.titleLeading,
    this.onTitleTap,
    this.backgroundColor,
    this.appBarColor,
    this.automaticallyImplyLeading = true,
  });

  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final Widget? leading;
  final Widget? titleLeading;
  final VoidCallback? onTitleTap;
  final Color? backgroundColor;
  final Color? appBarColor;
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    final barColor = appBarColor ?? AppColors.bgChat;
    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.bgChat,
      appBar: AppBar(
        backgroundColor: barColor,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: automaticallyImplyLeading,
        leading: leading,
        titleSpacing: leading == null ? 16 : 0,
        title: onTitleTap == null
            ? _AppBarTitle(
                title: title,
                subtitle: subtitle,
                titleLeading: titleLeading,
              )
            : InkWell(
                onTap: onTitleTap,
                mouseCursor: SystemMouseCursors.click,
                borderRadius: BorderRadius.circular(8),
                child: _AppBarTitle(
                  title: title,
                  subtitle: subtitle,
                  titleLeading: titleLeading,
                ),
              ),
        actions: actions,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: ColoredBox(
            color: AppColors.divider,
            child: SizedBox(height: 1),
          ),
        ),
      ),
      body: body,
    );
  }
}

class _AppBarTitle extends StatelessWidget {
  const _AppBarTitle({
    required this.title,
    this.subtitle,
    this.titleLeading,
  });

  final String title;
  final String? subtitle;
  final Widget? titleLeading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        if (titleLeading != null) ...[
          titleLeading!,
          const SizedBox(width: 10),
        ],
        Expanded(
          child: subtitle == null || subtitle!.isEmpty
              ? Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
