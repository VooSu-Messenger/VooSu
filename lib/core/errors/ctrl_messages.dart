abstract final class CtrlMessages {
  static String messageFor(int? code, {Map<String, dynamic>? params}) {
    switch (code) {
      case 200:
      case 201:
        return 'Готово';
      case 205:
        return 'Сессия завершена';
      case 400:
        return 'Некорректный запрос';
      case 401:
        return 'Ошибка авторизации';
      case 403:
        return 'Нет доступа';
      case 404:
        return 'Не найдено';
      case 426:
        return 'Нужно обновить приложение';
      case 429:
        final wait = params?['wait'];
        if (wait is num && wait > 0) {
          return 'Повторите через ${wait.round()} с';
        }
        return 'Слишком много запросов';
      case 500:
        return 'Ошибка сервера';
      case 501:
        return 'Не поддерживается';
      case 503:
        return 'Сервис временно недоступен';
      default:
        return 'Неизвестная ошибка';
    }
  }

  static bool isSuccess(int? code) => code != null && code >= 200 && code < 300;

  static bool isUnauthorized(int? code) => code == 401;
}
