const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// e.g. `08 Dec 2026, 16:42:05`.
String formatDateTime(DateTime time) {
  final t = time.toLocal();
  return '${_two(t.day)} ${_months[t.month - 1]} ${t.year}, '
      '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

/// e.g. `16:42:05`.
String formatTime(DateTime time) {
  final t = time.toLocal();
  return '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';
}

String pluralize(int count, String singular, [String? plural]) =>
    '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';
