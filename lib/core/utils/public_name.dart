String titleFromPublic(dynamic public, {String fallback = ''}) {
  if (public is! Map) {
    return fallback;
  }

  final fn = public['fn']?.toString().trim() ?? '';
  final ln = public['ln']?.toString().trim() ?? '';
  final parts = <String>[if (fn.isNotEmpty) fn, if (ln.isNotEmpty) ln];
  if (parts.isEmpty) {
    return fallback;
  }

  return parts.join(' ');
}
