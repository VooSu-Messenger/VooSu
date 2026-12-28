// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'VooSu';

  @override
  String get loginOrCreateAccount => 'Войти или создать аккаунт';

  @override
  String get email => 'Email';

  @override
  String get signIn => 'Войти';

  @override
  String codeSentTo(String email) {
    return 'Код отправлен на $email';
  }

  @override
  String get code => 'Код';

  @override
  String get codeHint => '6 цифр';

  @override
  String get cancel => 'Отмена';

  @override
  String resendIn(int seconds) {
    return 'Повтор через $seconds с';
  }

  @override
  String get resendAgain => 'Отправить снова';

  @override
  String get chats => 'Чаты';

  @override
  String get foldersAll => 'Все';

  @override
  String get editFolders => 'Папки';

  @override
  String get foldersHint =>
      'Создавайте папки и добавляйте в них чаты из меню чата';

  @override
  String get noFolders => 'Папок пока нет';

  @override
  String get createFolder => 'Новая папка';

  @override
  String get renameFolder => 'Переименовать';

  @override
  String get deleteFolder => 'Удалить папку';

  @override
  String deleteFolderConfirm(String name) {
    return 'Удалить папку «$name»?';
  }

  @override
  String get folderName => 'Название папки';

  @override
  String folderChatsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count чата',
      many: '$count чатов',
      few: '$count чата',
      one: '$count чат',
      zero: 'Нет чатов',
    );
    return '$_temp0';
  }

  @override
  String get addToFolder => 'В папку';

  @override
  String get emailEmpty => 'Email не задан';

  @override
  String get emailChangeHint =>
      'Email используется для входа. Изменение сохраняется на этом устройстве';

  @override
  String get saveEmail => 'Сохранить';

  @override
  String get emailSaved => 'Email сохранён';

  @override
  String get search => 'Поиск';

  @override
  String get searchSectionChats => 'Чаты';

  @override
  String get searchSectionPeople => 'Пользователи';

  @override
  String get searchSectionGroups => 'Группы';

  @override
  String get searchSectionMessages => 'Сообщения';

  @override
  String get searchOfflineHint => 'Офлайн: локальные чаты и кэш пользователей';

  @override
  String get settings => 'Настройки';

  @override
  String get logout => 'Выйти';

  @override
  String get retry => 'Повторить';

  @override
  String get ok => 'OK';

  @override
  String get noChats => 'Нет чатов';

  @override
  String get searchHint => 'Имя или @username';

  @override
  String get createGroup => 'Новая группа';

  @override
  String get groupName => 'Название группы';

  @override
  String get create => 'Создать';

  @override
  String get leaveGroup => 'Выйти из группы';

  @override
  String get leaveGroupConfirm => 'Выйти из этой группы?';

  @override
  String get groupInfo => 'Участники';

  @override
  String get inviteMember => 'Пригласить';

  @override
  String get kickMember => 'Исключить';

  @override
  String kickMemberConfirm(String name) {
    return 'Исключить $name из группы?';
  }

  @override
  String get deleteGroup => 'Удалить группу';

  @override
  String get deleteGroupConfirm => 'Удалить группу для всех участников?';

  @override
  String get owner => 'Владелец';

  @override
  String get you => 'Вы';

  @override
  String get enterQuery => 'Введите запрос';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get nameAndSurname => 'Имя и фамилия';

  @override
  String get nameVisibilityHint => 'Как вас видят в чатах и поиске';

  @override
  String get name => 'Имя';

  @override
  String get surname => 'Фамилия';

  @override
  String get saveName => 'Сохранить';

  @override
  String get usernameRulesHint =>
      'Уникальный логин для поиска: латиница, цифры и _';

  @override
  String get username => 'Имя пользователя';

  @override
  String get saveUsername => 'Сохранить';

  @override
  String get nameSaved => 'Имя и фамилия сохранены';

  @override
  String get usernameSaved => 'Имя пользователя сохранено';

  @override
  String get accountSection => 'Аккаунт';

  @override
  String get logoutConfirm => 'Выйти из аккаунта?';

  @override
  String get noMessages => 'Нет сообщений';

  @override
  String get messageHint => 'Сообщение';

  @override
  String get typing => 'печатает...';

  @override
  String get deleteMessage => 'Удалить';

  @override
  String get deleteMessageConfirm => 'Удалить это сообщение?';

  @override
  String get connectionLost => 'Нет соединения';

  @override
  String get reconnecting => 'Подключение...';

  @override
  String get draft => 'Черновик';

  @override
  String get online => 'в сети';

  @override
  String get lastSeenPlaceholder => 'был(а) недавно';

  @override
  String get peerProfile => 'Профиль';

  @override
  String get selectChat => 'Выберите чат';

  @override
  String get composerLocked => 'Нельзя отправить сообщение';

  @override
  String get changePhoto => 'Сменить фото';

  @override
  String get removePhoto => 'Удалить фото';

  @override
  String get photoUpdated => 'Фото обновлено';

  @override
  String get photoRemoved => 'Фото удалено';

  @override
  String get photoUploadFailed => 'Не удалось загрузить фото';

  @override
  String get choosePhoto => 'Выбрать фото';

  @override
  String get takePhoto => 'Сделать фото';

  @override
  String get forwardMessage => 'Переслать';

  @override
  String forwardedFrom(String name) {
    return 'Переслано от $name';
  }

  @override
  String get forwardSend => 'Переслать';

  @override
  String get forwarded => 'Переслано';

  @override
  String get noChatsToForward => 'Нет чатов для пересылки';
}
