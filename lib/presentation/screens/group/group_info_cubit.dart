import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:voosu/domain/entities/group_member.dart';
import 'package:voosu/domain/usecases/chat/delete_group.dart';
import 'package:voosu/domain/usecases/chat/invite_to_group.dart';
import 'package:voosu/domain/usecases/chat/kick_group_member.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/list_group_members.dart';

class GroupInfoState {
  const GroupInfoState({
    this.members = const [],
    this.loading = true,
    this.busy = false,
    this.left = false,
    this.error,
  });

  final List<GroupMember> members;
  final bool loading;
  final bool busy;
  final bool left;
  final String? error;

  GroupInfoState copyWith({
    List<GroupMember>? members,
    bool? loading,
    bool? busy,
    bool? left,
    String? error,
    bool clearError = false,
  }) {
    return GroupInfoState(
      members: members ?? this.members,
      loading: loading ?? this.loading,
      busy: busy ?? this.busy,
      left: left ?? this.left,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class GroupInfoCubit extends Cubit<GroupInfoState> {
  GroupInfoCubit(
    this._topicId,
    this._myUserId,
    this._listMembers,
    this._invite,
    this._kick,
    this._leave,
    this._deleteGroup,
  ) : super(const GroupInfoState());

  final String _topicId;
  final String? _myUserId;
  final ListGroupMembers _listMembers;
  final InviteToGroup _invite;
  final KickGroupMember _kick;
  final LeaveChat _leave;
  final DeleteGroup _deleteGroup;

  String? get myUserId => _myUserId;

  GroupMember? get me {
    final id = _myUserId;
    if (id == null) {
      return null;
    }
    
    for (final m in state.members) {
      if (m.userId == id) return m;
    }

    return null;
  }

  bool get canInvite => me?.canManage ?? false;

  bool get canDeleteGroup => me?.isOwner ?? false;

  bool canKick(GroupMember member) {
    final self = me;
    if (self == null || !self.canManage) {
      return false;
    }

    if (member.userId == _myUserId) {
      return false;
    }

    if (member.isOwner) {
      return false;
    }

    if (self.isOwner) {
      return true;
    }

    return !member.canManage;
  }

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final members = await _listMembers(_topicId);
      emit(state.copyWith(members: members, loading: false));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<void> invite(String userId) async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _invite(_topicId, userId);
      final members = await _listMembers(_topicId);
      emit(state.copyWith(members: members, busy: false));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> kick(String userId) async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _kick(_topicId, userId);
      final members = await _listMembers(_topicId);
      emit(state.copyWith(members: members, busy: false));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> leave() async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _leave(_topicId);
      emit(state.copyWith(busy: false, left: true));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }

  Future<void> deleteGroup() async {
    if (state.busy) return;

    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _deleteGroup(_topicId);
      emit(state.copyWith(busy: false, left: true));
    } catch (e) {
      emit(state.copyWith(busy: false, error: e.toString()));
    }
  }
}
