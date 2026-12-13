import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/core/theme/app_theme.dart';
import 'package:voosu/core/theme/surface_tokens.dart';
import 'package:voosu/presentation/screens/search/search_cubit.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';
import 'package:voosu/presentation/widgets/pressable_scale.dart';
import 'package:voosu/presentation/widgets/skeleton.dart';

typedef SearchOpenChat = void Function(
  BuildContext context,
  String topicId,
  String title,
);

class SearchResultsPanel extends StatelessWidget {
  const SearchResultsPanel({super.key, required this.onOpenChat});

  final SearchOpenChat onOpenChat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<SearchCubit, SearchState>(
      builder: (context, state) {
        if (state.isEmptyQuery) {
          return const SizedBox.shrink();
        }

        final showSkeleton = state.loadingRemote && !state.hasAnyResults;
        if (showSkeleton) {
          return const SkeletonList(count: 5);
        }

        if (state.error != null && !state.hasAnyResults) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () =>
                        context.read<SearchCubit>().setQuery(state.query),
                    child: Text(l10n.retry),
                  ),
                ],
              ),
            ),
          );
        }

        if (!state.hasAnyResults && !state.loadingRemote) {
          return Center(
            child: Text(
              l10n.nothingFound,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            if (state.offline)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: Text(
                  l10n.searchOfflineHint,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            if (state.chats.isNotEmpty) ...[
              _SectionTitle(l10n.searchSectionChats),
              for (final chat in state.chats)
                _HitRow(
                  title: chat.title,
                  subtitle:
                      chat.lastMessagePreview ??
                      (chat.username != null && chat.username!.isNotEmpty
                          ? '@${chat.username}'
                          : null),
                  isGroup: chat.id.startsWith('grp'),
                  photoFileId: chat.photoFileId,
                  onTap: () => onOpenChat(context, chat.id, chat.title),
                ),
              const SizedBox(height: 8),
            ],
            if (state.messages.isNotEmpty) ...[
              _SectionTitle(l10n.searchSectionMessages),
              for (final hit in state.messages)
                _HitRow(
                  title: hit.chatTitle?.isNotEmpty == true
                      ? hit.chatTitle!
                      : hit.topicId,
                  subtitle: hit.text,
                  isGroup: hit.topicId.startsWith('grp'),
                  onTap: () => onOpenChat(
                    context,
                    hit.topicId,
                    hit.chatTitle?.isNotEmpty == true
                        ? hit.chatTitle!
                        : hit.topicId,
                  ),
                ),
              const SizedBox(height: 8),
            ],
            if (state.loadingRemote || state.people.isNotEmpty) ...[
              _SectionTitle(l10n.searchSectionPeople),
              if (state.loadingRemote && state.people.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                for (final hit in state.people)
                  _HitRow(
                    title: hit.title,
                    subtitle: hit.subtitle,
                    photoFileId: hit.photoFileId,
                    onTap: () => onOpenChat(context, hit.topicId, hit.title),
                  ),
              const SizedBox(height: 8),
            ],
            if (state.groups.isNotEmpty) ...[
              _SectionTitle(l10n.searchSectionGroups),
              for (final hit in state.groups)
                _HitRow(
                  title: hit.title,
                  subtitle: hit.topicId,
                  isGroup: true,
                  photoFileId: hit.photoFileId,
                  onTap: () => onOpenChat(context, hit.topicId, hit.title),
                ),
            ],
            if (state.error != null &&
                state.people.isEmpty &&
                state.hasAnyResults)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  state.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: AppColors.textSecondary,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow({
    required this.title,
    required this.onTap,
    this.subtitle,
    this.isGroup = false,
    this.photoFileId,
  });

  final String title;
  final String? subtitle;
  final bool isGroup;
  final String? photoFileId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(borderRadius: SurfaceTokens.smRadius),
        child: Row(
          children: [
            AvatarPlaceholder(
              title: title,
              size: 40,
              isGroup: isGroup,
              photoFileId: photoFileId,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
