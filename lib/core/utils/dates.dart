import 'package:intl/intl.dart';

String dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String monthKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  return '${date.year}-$month';
}

DateTime? parseDateKey(String? key) {
  if (key == null || key.isEmpty) return null;
  return DateTime.tryParse(key);
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime today() => dateOnly(DateTime.now());

String todayKey() => dateKey(today());

String dateKeyFromDate(DateTime date) => dateKey(dateOnly(date));

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return value[0].toUpperCase() + value.substring(1);
}

String monthTitle(DateTime month) {
  return _capitalize(DateFormat('LLLL yyyy', 'ru_RU').format(month));
}

String monthShortTitle(DateTime month) {
  return _capitalize(DateFormat('LLL yyyy', 'ru_RU').format(month));
}

String dayWithWeekday(DateTime date) {
  return _capitalize(DateFormat('EEEE, d MMMM', 'ru_RU').format(date));
}

String shortDate(String? key) {
  final date = parseDateKey(key);
  if (date == null) return '';
  return DateFormat('d MMM', 'ru_RU').format(date);
}

String shortDateWithWeekday(String? key) {
  final date = parseDateKey(key);
  if (date == null) return '';
  return _capitalize(DateFormat('EEE, d MMM', 'ru_RU').format(date));
}

String taskTimeLabel(String? date, String? time) {
  if (time != null && time.isNotEmpty) return time;
  return shortDate(date);
}

String dayHeader(String key) {
  final date = parseDateKey(key);
  if (date == null) return key;
  final now = today();
  if (date == now) return 'Сегодня';
  if (date == now.subtract(const Duration(days: 1))) return 'Вчера';
  if (date == now.add(const Duration(days: 1))) return 'Завтра';
  return _capitalize(DateFormat('d MMMM, EEEE', 'ru_RU').format(date));
}

String monthRangeTitle(DateTime month) {
  return monthTitle(month);
}

DateTime startOfMonth(DateTime date) => DateTime(date.year, date.month);

DateTime endOfMonth(DateTime date) => DateTime(date.year, date.month + 1);

DateTime startOfWeek(DateTime date) {
  final day = dateOnly(date);
  return day.subtract(Duration(days: day.weekday - 1));
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

bool isToday(DateTime date) => isSameDay(date, DateTime.now());

bool isTomorrow(DateTime date) {
  return isSameDay(date, DateTime.now().add(const Duration(days: 1)));
}

bool isThisWeek(DateTime date) {
  final start = startOfWeek(DateTime.now());
  final end = start.add(const Duration(days: 7));
  return !date.isBefore(start) && date.isBefore(end);
}

int daysInMonth(DateTime month) {
  final firstNext = DateTime(month.year, month.month + 1, 1);
  return firstNext.subtract(const Duration(days: 1)).day;
}

String weekdayShort(DateTime date) {
  return _capitalize(DateFormat('EE', 'ru_RU').format(date));
}

String dayNumber(DateTime date) => date.day.toString();

String timeNowLabel() {
  return DateFormat('HH:mm', 'ru_RU').format(DateTime.now());
}
