import 'package:intl/intl.dart';

final _time = DateFormat('HH:mm');
final _dayMonth = DateFormat('dd MMM');
final _full = DateFormat('EEE, d MMM yyyy');
final _fullTime = DateFormat('EEE, d MMM · HH:mm');

String fmtTime(DateTime d) => _time.format(d);
String fmtDayMonth(DateTime d) => _dayMonth.format(d).toUpperCase();
String fmtFullDate(DateTime d) => _full.format(d);
String fmtFullDateTime(DateTime d) => _fullTime.format(d);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String relativeDay(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return DateFormat('EEE, d MMM').format(d);
}

String timeAgo(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) {
    final h = diff.inHours;
    final m = diff.inMinutes % 60;
    return m == 0 ? '${h}h ago' : '${h}h ${m}m ago';
  }
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('d MMM yyyy').format(d);
}
