import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'VooSu'**
  String get appTitle;

  /// No description provided for @loginOrCreateAccount.
  ///
  /// In ru, this message translates to:
  /// **'Войти или создать аккаунт'**
  String get loginOrCreateAccount;

  /// No description provided for @email.
  ///
  /// In ru, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @signIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get signIn;

  /// No description provided for @codeSentTo.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен на {email}'**
  String codeSentTo(String email);

  /// No description provided for @code.
  ///
  /// In ru, this message translates to:
  /// **'Код'**
  String get code;

  /// No description provided for @codeHint.
  ///
  /// In ru, this message translates to:
  /// **'6 цифр'**
  String get codeHint;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @resendIn.
  ///
  /// In ru, this message translates to:
  /// **'Повтор через {seconds} с'**
  String resendIn(int seconds);

  /// No description provided for @resendAgain.
  ///
  /// In ru, this message translates to:
  /// **'Отправить снова'**
  String get resendAgain;

  /// No description provided for @chats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get chats;

  /// No description provided for @foldersAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get foldersAll;

  /// No description provided for @editFolders.
  ///
  /// In ru, this message translates to:
  /// **'Папки'**
  String get editFolders;

  /// No description provided for @foldersHint.
  ///
  /// In ru, this message translates to:
  /// **'Создавайте папки и добавляйте в них чаты из меню чата'**
  String get foldersHint;

  /// No description provided for @noFolders.
  ///
  /// In ru, this message translates to:
  /// **'Папок пока нет'**
  String get noFolders;

  /// No description provided for @createFolder.
  ///
  /// In ru, this message translates to:
  /// **'Новая папка'**
  String get createFolder;

  /// No description provided for @renameFolder.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get renameFolder;

  /// No description provided for @deleteFolder.
  ///
  /// In ru, this message translates to:
  /// **'Удалить папку'**
  String get deleteFolder;

  /// No description provided for @deleteFolderConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить папку «{name}»?'**
  String deleteFolderConfirm(String name);

  /// No description provided for @folderName.
  ///
  /// In ru, this message translates to:
  /// **'Название папки'**
  String get folderName;

  /// No description provided for @folderChatsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, =0{Нет чатов} one{{count} чат} few{{count} чата} many{{count} чатов} other{{count} чата}}'**
  String folderChatsCount(int count);

  /// No description provided for @addToFolder.
  ///
  /// In ru, this message translates to:
  /// **'В папку'**
  String get addToFolder;

  /// No description provided for @emailEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Email не задан'**
  String get emailEmpty;

  /// No description provided for @emailChangeHint.
  ///
  /// In ru, this message translates to:
  /// **'Email используется для входа. Изменение сохраняется на этом устройстве'**
  String get emailChangeHint;

  /// No description provided for @saveEmail.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get saveEmail;

  /// No description provided for @emailSaved.
  ///
  /// In ru, this message translates to:
  /// **'Email сохранён'**
  String get emailSaved;

  /// No description provided for @search.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get search;

  /// No description provided for @searchSectionChats.
  ///
  /// In ru, this message translates to:
  /// **'Чаты'**
  String get searchSectionChats;

  /// No description provided for @searchSectionPeople.
  ///
  /// In ru, this message translates to:
  /// **'Пользователи'**
  String get searchSectionPeople;

  /// No description provided for @searchSectionGroups.
  ///
  /// In ru, this message translates to:
  /// **'Группы'**
  String get searchSectionGroups;

  /// No description provided for @searchSectionMessages.
  ///
  /// In ru, this message translates to:
  /// **'Сообщения'**
  String get searchSectionMessages;

  /// No description provided for @searchOfflineHint.
  ///
  /// In ru, this message translates to:
  /// **'Офлайн: локальные чаты и кэш пользователей'**
  String get searchOfflineHint;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @ok.
  ///
  /// In ru, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @noChats.
  ///
  /// In ru, this message translates to:
  /// **'Нет чатов'**
  String get noChats;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Имя или @username'**
  String get searchHint;

  /// No description provided for @createGroup.
  ///
  /// In ru, this message translates to:
  /// **'Новая группа'**
  String get createGroup;

  /// No description provided for @groupName.
  ///
  /// In ru, this message translates to:
  /// **'Название группы'**
  String get groupName;

  /// No description provided for @create.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get create;

  /// No description provided for @leaveGroup.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из группы'**
  String get leaveGroup;

  /// No description provided for @leaveGroupConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из этой группы?'**
  String get leaveGroupConfirm;

  /// No description provided for @groupInfo.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get groupInfo;

  /// No description provided for @inviteMember.
  ///
  /// In ru, this message translates to:
  /// **'Пригласить'**
  String get inviteMember;

  /// No description provided for @kickMember.
  ///
  /// In ru, this message translates to:
  /// **'Исключить'**
  String get kickMember;

  /// No description provided for @kickMemberConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Исключить {name} из группы?'**
  String kickMemberConfirm(String name);

  /// No description provided for @deleteGroup.
  ///
  /// In ru, this message translates to:
  /// **'Удалить группу'**
  String get deleteGroup;

  /// No description provided for @deleteGroupConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить группу для всех участников?'**
  String get deleteGroupConfirm;

  /// No description provided for @owner.
  ///
  /// In ru, this message translates to:
  /// **'Владелец'**
  String get owner;

  /// No description provided for @you.
  ///
  /// In ru, this message translates to:
  /// **'Вы'**
  String get you;

  /// No description provided for @enterQuery.
  ///
  /// In ru, this message translates to:
  /// **'Введите запрос'**
  String get enterQuery;

  /// No description provided for @nothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get nothingFound;

  /// No description provided for @nameAndSurname.
  ///
  /// In ru, this message translates to:
  /// **'Имя и фамилия'**
  String get nameAndSurname;

  /// No description provided for @nameVisibilityHint.
  ///
  /// In ru, this message translates to:
  /// **'Как вас видят в чатах и поиске'**
  String get nameVisibilityHint;

  /// No description provided for @name.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get name;

  /// No description provided for @surname.
  ///
  /// In ru, this message translates to:
  /// **'Фамилия'**
  String get surname;

  /// No description provided for @saveName.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get saveName;

  /// No description provided for @usernameRulesHint.
  ///
  /// In ru, this message translates to:
  /// **'Уникальный логин для поиска: латиница, цифры и _'**
  String get usernameRulesHint;

  /// No description provided for @username.
  ///
  /// In ru, this message translates to:
  /// **'Имя пользователя'**
  String get username;

  /// No description provided for @saveUsername.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get saveUsername;

  /// No description provided for @nameSaved.
  ///
  /// In ru, this message translates to:
  /// **'Имя и фамилия сохранены'**
  String get nameSaved;

  /// No description provided for @usernameSaved.
  ///
  /// In ru, this message translates to:
  /// **'Имя пользователя сохранено'**
  String get usernameSaved;

  /// No description provided for @accountSection.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт'**
  String get accountSection;

  /// No description provided for @logoutConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get logoutConfirm;

  /// No description provided for @noMessages.
  ///
  /// In ru, this message translates to:
  /// **'Нет сообщений'**
  String get noMessages;

  /// No description provided for @messageHint.
  ///
  /// In ru, this message translates to:
  /// **'Сообщение'**
  String get messageHint;

  /// No description provided for @typing.
  ///
  /// In ru, this message translates to:
  /// **'печатает...'**
  String get typing;

  /// No description provided for @deleteMessage.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get deleteMessage;

  /// No description provided for @deleteMessageConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить это сообщение?'**
  String get deleteMessageConfirm;

  /// No description provided for @connectionLost.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения'**
  String get connectionLost;

  /// No description provided for @reconnecting.
  ///
  /// In ru, this message translates to:
  /// **'Подключение...'**
  String get reconnecting;

  /// No description provided for @draft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get draft;

  /// No description provided for @online.
  ///
  /// In ru, this message translates to:
  /// **'в сети'**
  String get online;

  /// No description provided for @lastSeenPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'был(а) недавно'**
  String get lastSeenPlaceholder;

  /// No description provided for @peerProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get peerProfile;

  /// No description provided for @selectChat.
  ///
  /// In ru, this message translates to:
  /// **'Выберите чат'**
  String get selectChat;

  /// No description provided for @composerLocked.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя отправить сообщение'**
  String get composerLocked;

  /// No description provided for @changePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Сменить фото'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фото'**
  String get removePhoto;

  /// No description provided for @photoUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Фото обновлено'**
  String get photoUpdated;

  /// No description provided for @photoRemoved.
  ///
  /// In ru, this message translates to:
  /// **'Фото удалено'**
  String get photoRemoved;

  /// No description provided for @photoUploadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить фото'**
  String get photoUploadFailed;

  /// No description provided for @choosePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать фото'**
  String get choosePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Сделать фото'**
  String get takePhoto;

  /// No description provided for @forwardMessage.
  ///
  /// In ru, this message translates to:
  /// **'Переслать'**
  String get forwardMessage;

  /// No description provided for @forwardedFrom.
  ///
  /// In ru, this message translates to:
  /// **'Переслано от {name}'**
  String forwardedFrom(String name);

  /// No description provided for @forwardSend.
  ///
  /// In ru, this message translates to:
  /// **'Переслать'**
  String get forwardSend;

  /// No description provided for @forwarded.
  ///
  /// In ru, this message translates to:
  /// **'Переслано'**
  String get forwarded;

  /// No description provided for @noChatsToForward.
  ///
  /// In ru, this message translates to:
  /// **'Нет чатов для пересылки'**
  String get noChatsToForward;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
