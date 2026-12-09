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
