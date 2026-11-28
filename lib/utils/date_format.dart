const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthName(int month) => _months[month - 1];

String monthAbbrev(int month) => _months[month - 1].substring(0, 3);

/// 18:30 -> "6:30 PM"
String formatTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final suffix = t.hour < 12 ? 'AM' : 'PM';
  return '$hour:$minute $suffix';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const List<String> _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Sat, Nov 7"
String formatDay(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${monthAbbrev(d.month)} ${d.day}';

/// A sensible starting time for a new scheduled post on [day]: the next
/// full hour if that's today, otherwise 6:00 PM.
DateTime defaultScheduleTime(DateTime day) {
  final now = DateTime.now();
  if (isSameDay(day, now)) {
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }
  return DateTime(day.year, day.month, day.day, 18);
}
