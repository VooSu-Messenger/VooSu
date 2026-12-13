import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:voosu/core/di/service_locator.dart';
import 'package:voosu/core/l10n/context_l10n.dart';
import 'package:voosu/domain/entities/search_hit.dart';
import 'package:voosu/domain/usecases/search/search_contacts.dart';
import 'package:voosu/presentation/screens/group/group_info_cubit.dart';
import 'package:voosu/presentation/screens/media/chat_media_screen.dart';
import 'package:voosu/presentation/widgets/app_scaffold.dart';
import 'package:voosu/presentation/widgets/avatar_placeholder.dart';

class GroupInfoScreen extends StatelessWidget {
  const GroupInfoScreen({
    super.key,
    required this.topicId,
    required this.title,
    this.photoFileId,
    this.embedded = false,
  });

  final String topicId;
  final String title;
  final String? photoFileId;
  final bool embedded;

  Future<void> _confirmLeave(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.leaveGroup),
        content: Text(l10n.leaveGroupConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.leaveGroup),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<GroupInfoCubit>().leave();
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteGroup),
        content: Text(l10n.deleteGroupConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.deleteGroup),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<GroupInfoCubit>().deleteGroup();
    }
  }

  Future<void> _confirmKick(
    BuildContext context,
    String userId,
    String name,
  ) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.kickMember),
        content: Text(l10n.kickMemberConfirm(name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.kickMember),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await context.read<GroupInfoCubit>().kick(userId);
    }
  }

  Future<void> _invite(BuildContext context) async {
    final cubit = context.read<GroupInfoCubit>();
    final existing = cubit.state.members.map((m) => m.userId).toSet();
    final hit = await showModalBottomSheet<SearchHit>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _InviteSheet(excludeUserIds: existing),
    );
    if (hit != null && context.mounted) {
      await cubit.invite(hit.topicId);
    }
  }

  Future<void> _changePhoto(BuildContext context) async {
    final cubit = context.read<GroupInfoCubit>();
    if (!cubit.canManagePhoto) return;
    final l10n = context.l10n;
    final hasPhoto = cubit.state.photoFileId != null;
    final cameraAvailable = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        void pick(ImageSource source) {
          Navigator.of(sheetContext).pop();
          cubit.changePhoto(source: source);
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.changePhoto),
                onTap: () => pick(ImageSource.gallery),
              ),
              if (cameraAvailable)
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(l10n.takePhoto),
                  onTap: () => pick(ImageSource.camera),
                ),
              if (hasPhoto)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                  title: Text(
                    l10n.removePhoto,
                    style: TextStyle(
                      color: Theme.of(sheetContext).colorScheme.error,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    cubit.removePhoto();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.close_rounded),
                title: Text(l10n.cancel),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) =>
          getIt<GroupInfoCubit>(param1: topicId, param2: photoFileId)..load(),
      child: BlocListener<GroupInfoCubit, GroupInfoState>(
        listenWhen: (prev, next) => !prev.left && next.left,
        listener: (context, state) {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          context.go('/home');
        },
        child: Builder(
          builder: (context) {
            final actions = [
              BlocBuilder<GroupInfoCubit, GroupInfoState>(
                builder: (context, state) {
                  final cubit = context.read<GroupInfoCubit>();
                  if (!cubit.canInvite) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    tooltip: l10n.inviteMember,
                    onPressed: state.busy || state.uploadingPhoto
                        ? null
                        : () => _invite(context),
                    icon: const Icon(Icons.person_add_alt_1),
                  );
                },
              ),
            ];
            final body = BlocBuilder<GroupInfoCubit, GroupInfoState>(
              builder: (context, state) {
                final cubit = context.read<GroupInfoCubit>();
                if (state.loading && state.members.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Column(
                  children: [
                    if (state.error != null)
                      MaterialBanner(
                        content: Text(state.error!),
                        actions: [
                          TextButton(
                            onPressed: () => cubit.load(),
                            child: Text(l10n.retry),
                          ),
                        ],
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap:
                                cubit.canManagePhoto &&
                                    !state.busy &&
                                    !state.uploadingPhoto
                                ? () => _changePhoto(context)
                                : null,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                AvatarPlaceholder(
                                  title: title,
                                  size: 88,
                                  isGroup: true,
                                  photoFileId: state.photoFileId,
                                ),
                                if (state.uploadingPhoto)
                                  const SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (cubit.canManagePhoto) ...[
                            const SizedBox(height: 4),
                            TextButton(
                              onPressed: state.busy || state.uploadingPhoto
                                  ? null
                                  : () => _changePhoto(context),
                              child: Text(l10n.changePhoto),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.perm_media_outlined),
                      title: const Text('Медиа'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showChatMediaScreen(
                        context,
                        topicId: topicId,
                        title: title,
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        itemCount: state.members.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final member = state.members[index];
                          final isMe = member.userId == cubit.myUserId;
                          final subtitle = [
                            if (member.isOwner) l10n.owner,
                            if (member.username != null) '@${member.username}',
                            if (isMe) l10n.you,
                          ].join(' · ');
                          return ListTile(
                            leading: AvatarPlaceholder(
                              title: member.title,
                              size: 40,
                              photoFileId: member.photoFileId,
                            ),
                            title: Text(member.title),
                            subtitle: subtitle.isEmpty ? null : Text(subtitle),
                            trailing: cubit.canKick(member)
                                ? IconButton(
                                    tooltip: l10n.kickMember,
                                    onPressed: state.busy
                                        ? null
                                        : () => _confirmKick(
                                            context,
                                            member.userId,
                                            member.title,
                                          ),
                                    icon: const Icon(Icons.person_remove),
                                  )
                                : null,
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (cubit.canDeleteGroup)
                              OutlinedButton(
                                onPressed: state.busy
                                    ? null
                                    : () => _confirmDelete(context),
                                child: Text(l10n.deleteGroup),
                              ),
                            const SizedBox(height: 8),
                            FilledButton(
                              onPressed: state.busy
                                  ? null
                                  : () => _confirmLeave(context),
                              child: state.busy
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(l10n.leaveGroup),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
            if (embedded) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        ...actions,
                      ],
                    ),
                  ),
                  Expanded(child: body),
                ],
              );
            }
            return AppScaffold(title: title, actions: actions, body: body);
          },
        ),
      ),
    );
  }
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.excludeUserIds});

  final Set<String> excludeUserIds;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _controller = TextEditingController();
  List<SearchHit> _results = const [];
  bool _loading = false;
  String? _error;
  Timer? _debounce;
  int _gen = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _gen++;
      setState(() {
        _results = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final gen = ++_gen;
    _debounce = Timer(const Duration(milliseconds: 350), () {
      unawaited(_search(trimmed, gen));
    });
  }

  Future<void> _search(String query, int gen) async {
    try {
      final hits = await getIt<SearchContacts>()(query);
      if (!mounted || gen != _gen) return;
      setState(() {
        _results = hits
            .where((h) => !widget.excludeUserIds.contains(h.topicId))
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _loading = false;
        _error = e.toString();
        _results = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: _onQueryChanged,
              ),
            ),
            if (_loading) const LinearProgressIndicator(minHeight: 2),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
            Expanded(
              child: _results.isEmpty && !_loading
                  ? Center(child: Text(l10n.enterQuery))
                  : ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final hit = _results[index];
                        return ListTile(
                          leading: const Icon(Icons.person),
                          title: Text(hit.title),
                          onTap: () => Navigator.of(context).pop(hit),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
