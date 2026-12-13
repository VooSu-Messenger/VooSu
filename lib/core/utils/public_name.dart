String titleFromPublic(dynamic public, {String fallback = ''}) {
  if (public is! Map) {
    return fallback;
  }

  final fn = public['fn']?.toString().trim() ?? '';
  final ln = public['ln']?.toString().trim() ?? '';
  final parts = <String>[if (fn.isNotEmpty) fn, if (ln.isNotEmpty) ln];
  if (parts.isNotEmpty) {
    return parts.join(' ');
  }

  final un = public['un']?.toString().trim() ?? '';
  if (un.isNotEmpty) {
    return un;
  }

  return fallback;
}

const _delChar = '\u2421';

String? photoFromPublic(dynamic public) {
  if (public is! Map) {
    return null;
  }

  final value = public['photo'];
  if (value == null) {
    return null;
  }

  final text = value.toString().trim();
  if (text.isEmpty || text == _delChar) {
    return null;
  }
  return text;
}

bool hasExplicitPhoto(dynamic public) {
  return public is Map && public.containsKey('photo');
}
