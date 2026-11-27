/// Small, forgiving helpers for reading loosely-typed JSON.
library;

Map<String, dynamic> map(dynamic v) =>
    v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};

List<dynamic> list(dynamic v) => v is List ? v : const [];

Map<String, dynamic> firstMap(dynamic v) {
  final l = list(v);
  return l.isEmpty ? <String, dynamic>{} : map(l.first);
}

String str(dynamic v, [String fallback = '']) {
  if (v == null) return fallback;
  final s = v.toString();
  return s == 'null' ? fallback : s;
}

String? strOrNull(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  return (s.isEmpty || s == 'null') ? null : s;
}

/// Decodes the handful of HTML entities that leak into API strings.
String decodeEntities(String s) => s
    .replaceAll('&dagger;', '†')
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ');

num? numOrNull(dynamic v) {
  if (v is num) return v;
  if (v == null) return null;
  return num.tryParse(v.toString().replaceAll('%', '').trim());
}

DateTime? parseDate(dynamic v) {
  final s = strOrNull(v);
  if (s == null) return null;
  // ESPN sometimes omits seconds: 2026-11-27T20:00Z
  final fixed = RegExp(r'T\d{2}:\d{2}Z$').hasMatch(s)
      ? s.replaceFirst('Z', ':00Z')
      : s;
  return DateTime.tryParse(fixed)?.toLocal();
}
