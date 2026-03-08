extension DateExtensions on DateTime {
  String toIso8601DateOnly() => toIso8601String().split('T').first;

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  DateTime get startOfMonth => DateTime(year, month);

  DateTime get endOfMonth => DateTime(year, month + 1, 0, 23, 59, 59);
}
