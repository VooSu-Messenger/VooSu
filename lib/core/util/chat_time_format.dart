String formatChatListTime(DateTime? touched, {DateTime? now}) {
  if (touched == null) return '';
  final local = touched.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  final day = DateTime(local.year, local.month, local.day);
  final todayDay = DateTime(today.year, today.month, today.day);
  final diff = todayDay.difference(day).inDays;
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  if (diff == 0) return '$h:$m';
  if (diff == 1) return 'Вчера';
  final dd = local.day.toString().padLeft(2, '0');
  final mm = local.month.toString().padLeft(2, '0');
  if (local.year == today.year) return '$dd.$mm';
  return '$dd.$mm.${local.year}';
}

String _pluralRu(int n, String one, String few, String many) {
  final mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 14) {
    return many;
  }

  switch (n % 10) {
    case 1:
      return one;
    case 2:
    case 3:
    case 4:
      return few;
    default:
      return many;
  }
}

const _monthsGenitiveRu = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

String formatLastSeenRu(DateTime lastSeen, {DateTime? now}) {
  final local = lastSeen.toLocal();
  final current = (now ?? DateTime.now()).toLocal();
  final diff = current.difference(local);
  if (diff.isNegative || diff.inSeconds < 60) {
    return 'был(а) в сети только что';
  }

  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return 'был(а) в сети $m ${_pluralRu(m, 'минуту', 'минуты', 'минут')} назад';
  }

  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  final day = DateTime(local.year, local.month, local.day);
  final today = DateTime(current.year, current.month, current.day);
  final days = today.difference(day).inDays;
  if (days == 0) {
    return 'был(а) в сети сегодня в $h:$min';
  }

  if (days == 1) {
    return 'был(а) в сети вчера в $h:$min';
  }

  final date = '${local.day} ${_monthsGenitiveRu[local.month - 1]}';
  if (local.year == current.year) {
    return 'был(а) в сети $date';
  }

  return 'был(а) в сети $date ${local.year}';
}
