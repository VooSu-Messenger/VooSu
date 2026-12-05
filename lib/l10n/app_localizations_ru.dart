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
  String get search => 'Поиск';

  @override
  String get settings => 'Настройки';

  @override
  String get logout => 'Выйти';

  @override
  String get retry => 'Повторить';

  @override
  String get ok => 'OK';

  @override
  String get noChats => 'Нет чатов.\nНайдите пользователя через поиск';

  @override
  String get searchHint => 'Имя или @username';

  @override
  String get enterQuery => 'Введите запрос';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get nameAndSurname => 'Имя и фамилия';

  @override
  String get nameVisibilityHint => 'Как вас видят в чатах и поиске';

  @override
  String get firstName => 'Имя';

  @override
  String get lastName => 'Фамилия';

  @override
  String get saveName => 'Сохранить имя';

  @override
  String get usernameSection => 'Имя пользователя';

  @override
  String get usernameRulesHint =>
      'Уникальный логин для поиска: латиница, цифры и _';

  @override
  String get username => 'Username';

  @override
  String get usernameFieldHint => 'Как вас называть';

  @override
  String get saveUsername => 'Сохранить username';

  @override
  String get nameSaved => 'Имя и фамилия сохранены';

  @override
  String get usernameSaved => 'Имя пользователя сохранено';

  @override
  String get noMessages => 'Нет сообщений';

  @override
  String get loadEarlier => 'Загрузить раньше';

  @override
  String get messageHint => 'Сообщение';
}
