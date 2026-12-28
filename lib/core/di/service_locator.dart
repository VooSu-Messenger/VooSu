import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:voosu/core/auth/session_expired_guard.dart';
import 'package:voosu/core/config/app_config.dart';
import 'package:voosu/core/update/client_update_gate.dart';
import 'package:voosu/data/data_sources/local/e2e_key_store.dart';
import 'package:voosu/data/data_sources/local/secure_token_storage.dart';
import 'package:voosu/data/data_sources/sdk/voosu_sdk_gateway.dart';
import 'package:voosu/data/local/avatar_cache.dart';
import 'package:voosu/data/local/chat_folders_store.dart';
import 'package:voosu/data/local/draft_store.dart';
import 'package:voosu/data/local/pending_upload_store.dart';
import 'package:voosu/data/local/local_message_database.dart';
import 'package:voosu/data/local/media_cache.dart';
import 'package:voosu/data/local/outbox_worker.dart';
import 'package:voosu/data/local/own_profile_store.dart';
import 'package:voosu/data/local/people_search_cache.dart';
import 'package:voosu/data/push/push_notification_service.dart';
import 'package:voosu/data/repositories/auth_repository_impl.dart';
import 'package:voosu/data/repositories/chat_repository_impl.dart';
import 'package:voosu/data/repositories/profile_repository_impl.dart';
import 'package:voosu/data/repositories/search_repository_impl.dart';
import 'package:voosu/domain/repositories/auth_repository.dart';
import 'package:voosu/domain/repositories/chat_repository.dart';
import 'package:voosu/domain/repositories/profile_repository.dart';
import 'package:voosu/domain/repositories/search_repository.dart';
import 'package:voosu/domain/usecases/auth/has_session.dart';
import 'package:voosu/domain/usecases/auth/login_token.dart';
import 'package:voosu/domain/usecases/auth/logout.dart';
import 'package:voosu/domain/usecases/auth/request_email_code.dart';
import 'package:voosu/domain/usecases/auth/verify_email_code.dart';
import 'package:voosu/domain/usecases/chat/clear_group_photo.dart';
import 'package:voosu/domain/usecases/chat/delete_group.dart';
import 'package:voosu/domain/usecases/chat/delete_local_dialog.dart';
import 'package:voosu/domain/usecases/chat/delete_message.dart';
import 'package:voosu/domain/usecases/chat/forward_message.dart';
import 'package:voosu/domain/usecases/chat/get_group_photo.dart';
import 'package:voosu/domain/usecases/chat/invite_to_group.dart';
import 'package:voosu/domain/usecases/chat/kick_group_member.dart';
import 'package:voosu/domain/usecases/chat/leave_chat.dart';
import 'package:voosu/domain/usecases/chat/list_group_members.dart';
import 'package:voosu/domain/usecases/chat/load_earlier_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_media_messages.dart';
import 'package:voosu/domain/usecases/chat/observe_peer_last_seen.dart';
import 'package:voosu/domain/usecases/chat/observe_peer_online.dart';
import 'package:voosu/domain/usecases/chat/observe_typing.dart';
import 'package:voosu/domain/usecases/chat/send_attachment.dart';
import 'package:voosu/domain/usecases/chat/send_message.dart';
import 'package:voosu/domain/usecases/chat/send_typing.dart';
import 'package:voosu/domain/usecases/chat/set_dialog_prefs.dart';
import 'package:voosu/domain/usecases/chat/set_group_photo.dart';
import 'package:voosu/domain/usecases/chats/create_group_chat.dart';
import 'package:voosu/domain/usecases/chats/observe_chat_list.dart';
import 'package:voosu/domain/usecases/connection/connect.dart';
import 'package:voosu/domain/usecases/connection/watch_connection.dart';
import 'package:voosu/domain/usecases/profile/clear_profile_photo.dart';
import 'package:voosu/domain/usecases/profile/get_profile.dart';
import 'package:voosu/domain/usecases/profile/update_profile_name.dart';
import 'package:voosu/domain/usecases/profile/update_profile_photo.dart';
import 'package:voosu/domain/usecases/profile/update_username.dart';
import 'package:voosu/domain/usecases/search/search_contacts.dart';
import 'package:voosu/domain/usecases/search/search_messages.dart';
import 'package:voosu/presentation/screens/chat/chat_cubit.dart';
import 'package:voosu/presentation/screens/chats/chats_cubit.dart';
import 'package:voosu/presentation/screens/group/group_info_cubit.dart';
import 'package:voosu/presentation/screens/search/search_cubit.dart';
import 'package:voosu/presentation/screens/settings/settings_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

final GetIt getIt = GetIt.instance;

Future<void> setupServiceLocator(AppConfig config) async {
  final prefs = await SharedPreferences.getInstance();
  final packageInfo = await PackageInfo.fromPlatform();
  final appVersion = packageInfo.version;
  final appBuild = int.parse(packageInfo.buildNumber);
  final db = LocalMessageDatabase();

  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage())
    ..registerSingleton<SecureTokenStorage>(
      SecureTokenStorage(
        secureStorage: getIt<FlutterSecureStorage>(),
        prefs: prefs,
      ),
    )
    ..registerSingleton<E2eKeyStore>(
      E2eKeyStore(secureStorage: getIt<FlutterSecureStorage>(), prefs: prefs),
    )
    ..registerSingleton<LocalMessageDatabase>(db)
    ..registerSingleton<ClientUpdateGate>(ClientUpdateGate(prefs))
    ..registerSingleton<DraftStore>(DraftStore(prefs))
    ..registerSingleton<PendingUploadStore>(PendingUploadStore(prefs))
    ..registerSingleton<ChatFoldersStore>(ChatFoldersStore(prefs))
    ..registerSingleton<PeopleSearchCache>(PeopleSearchCache(prefs))
    ..registerLazySingleton<VooSuSdkGateway>(
      () => VooSuSdkGateway(
        getIt<AppConfig>(),
        getIt<SecureTokenStorage>(),
        getIt<E2eKeyStore>(),
        appVersion: appVersion,
        appBuild: appBuild,
      ),
    )
    ..registerLazySingleton<AvatarCache>(
      () => AvatarCache(getIt<VooSuSdkGateway>()),
    )
    ..registerLazySingleton<MediaCache>(
      () => MediaCache(getIt<VooSuSdkGateway>()),
    )
    ..registerLazySingleton<OutboxWorker>(
      () =>
          OutboxWorker(getIt<LocalMessageDatabase>(), getIt<VooSuSdkGateway>()),
    )
    ..registerLazySingleton<PushNotificationService>(
      () => PushNotificationService(
        getIt<VooSuSdkGateway>(),
        isTopicMuted: (topicId) async =>
            (await getIt<LocalMessageDatabase>().dialogById(topicId))?.muted ??
            false,
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        getIt<SecureTokenStorage>(),
        () => getIt<VooSuSdkGateway>(),
      ),
    )
    ..registerLazySingleton<ChatRepository>(
      () => ChatRepositoryImpl(
        getIt(),
        getIt<LocalMessageDatabase>(),
        getIt<OutboxWorker>(),
        getIt<AvatarCache>(),
        getIt<MediaCache>(),
        getIt<PendingUploadStore>(),
      ),
    )
    ..registerLazySingleton<SearchRepository>(
      () => SearchRepositoryImpl(
        getIt(),
        getIt<LocalMessageDatabase>(),
        getIt<PeopleSearchCache>(),
      ),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt()),
    )
    ..registerLazySingleton<OwnProfileStore>(
      () => OwnProfileStore(
        getIt<VooSuSdkGateway>(),
        getIt<AvatarCache>(),
        getIt<ProfileRepository>(),
        prefs,
      ),
    )
    ..registerFactory(() => HasSession(getIt()))
    ..registerFactory(() => RequestEmailCode(getIt()))
    ..registerFactory(() => VerifyEmailCode(getIt()))
    ..registerFactory(() => LoginToken(getIt()))
    ..registerFactory(
      () => Logout(
        getIt(),
        getIt(),
        getIt(),
        getIt<DraftStore>(),
        getIt<AvatarCache>(),
        getIt<OwnProfileStore>(),
      ),
    )
    ..registerLazySingleton<SessionExpiredGuard>(() => SessionExpiredGuard())
    ..registerFactory(() => Connect(getIt()))
    ..registerFactory(() => WatchConnection(getIt()))
    ..registerFactory(() => ObserveChatList(getIt()))
    ..registerFactory(() => CreateGroupChat(getIt()))
    ..registerFactory(() => LeaveChat(getIt()))
    ..registerFactory(() => DeleteLocalDialog(getIt()))
    ..registerFactory(() => ListGroupMembers(getIt()))
    ..registerFactory(() => GetGroupPhoto(getIt()))
    ..registerFactory(() => SetGroupPhoto(getIt()))
    ..registerFactory(() => ClearGroupPhoto(getIt()))
    ..registerFactory(() => InviteToGroup(getIt()))
    ..registerFactory(() => KickGroupMember(getIt()))
    ..registerFactory(() => DeleteGroup(getIt()))
    ..registerFactory(() => LoadEarlierMessages(getIt()))
    ..registerFactory(() => ObserveMessages(getIt()))
    ..registerFactory(() => ObservePeerOnline(getIt()))
    ..registerFactory(() => ObserveTyping(getIt()))
    ..registerFactory(() => ObservePeerLastSeen(getIt()))
    ..registerFactory(() => ObserveMediaMessages(getIt()))
    ..registerFactory(() => SendAttachment(getIt()))
    ..registerFactory(() => SetDialogPrefs(getIt()))
    ..registerFactory(() => SendMessage(getIt()))
    ..registerFactory(() => SendTyping(getIt()))
    ..registerFactory(() => DeleteMessage(getIt()))
    ..registerFactory(() => ForwardMessage(getIt()))
    ..registerFactory(() => SearchContacts(getIt()))
    ..registerFactory(() => SearchMessages(getIt()))
    ..registerFactory(() => GetProfile(getIt()))
    ..registerFactory(() => UpdateProfileName(getIt()))
    ..registerFactory(() => UpdateUsername(getIt()))
    ..registerFactory(() => UpdateProfilePhoto(getIt()))
    ..registerFactory(() => ClearProfilePhoto(getIt()))
    ..registerFactory(
      () => ChatsCubit(getIt(), getIt(), getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => SearchCubit(getIt(), getIt(), getIt()))
    ..registerFactory(
      () => SettingsCubit(
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt<OwnProfileStore>(),
      ),
    )
    ..registerFactoryParam<ChatCubit, String, void>(
      (topicId, _) => ChatCubit(
        topicId,
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
      ),
    )
    ..registerFactoryParam<GroupInfoCubit, String, String?>(
      (topicId, initialPhoto) => GroupInfoCubit(
        topicId,
        getIt<VooSuSdkGateway>().userId,
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        getIt(),
        initialPhotoFileId: initialPhoto,
      ),
    );

  getIt<VooSuSdkGateway>().onUnauthorized = () {
    unawaited(getIt<SessionExpiredGuard>().handle());
  };
  getIt<VooSuSdkGateway>().onUpdatePolicy = (policy) {
    getIt<ClientUpdateGate>().apply(policy);
  };
  getIt<OwnProfileStore>().start();
}
