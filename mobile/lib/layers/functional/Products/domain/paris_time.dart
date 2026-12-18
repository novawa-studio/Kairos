const Duration _parisWinterOffset = Duration(hours: 1);
const Duration _parisSummerOffset = Duration(hours: 2);

DateTime _lastSundayAtOneUtc(int year, int month) {
  final lastDayOfMonth = DateTime.utc(year, month + 1, 0, 1);
  return lastDayOfMonth.subtract(Duration(days: lastDayOfMonth.weekday % DateTime.daysPerWeek));
}

Duration parisOffsetAt(DateTime instant) {
  final utcInstant = instant.toUtc();
  final summerTimeStart = _lastSundayAtOneUtc(utcInstant.year, DateTime.march);
  final summerTimeEnd = _lastSundayAtOneUtc(utcInstant.year, DateTime.october);
  final isSummerTime = !utcInstant.isBefore(summerTimeStart) && utcInstant.isBefore(summerTimeEnd);
  return isSummerTime ? _parisSummerOffset : _parisWinterOffset;
}

DateTime parisWallClockOf(DateTime instant) => instant.toUtc().add(parisOffsetAt(instant));

String _twoDigits(int number) => number.toString().padLeft(2, '0');

String _calendarDateOfWallClock(DateTime wallClock) =>
    '${wallClock.year.toString().padLeft(4, '0')}-${_twoDigits(wallClock.month)}-${_twoDigits(wallClock.day)}';

String formatParisDate(String isoInstant) {
  final parsedInstant = DateTime.tryParse(isoInstant);
  if (parsedInstant == null) {
    return isoInstant;
  }
  final wallClock = parisWallClockOf(parsedInstant);
  return '${_twoDigits(wallClock.day)}/${_twoDigits(wallClock.month)}/${wallClock.year}';
}

String formatParisDateTime(String isoInstant) {
  final parsedInstant = DateTime.tryParse(isoInstant);
  if (parsedInstant == null) {
    return isoInstant;
  }
  final wallClock = parisWallClockOf(parsedInstant);
  return '${_twoDigits(wallClock.day)}/${_twoDigits(wallClock.month)}/${wallClock.year} ${_twoDigits(wallClock.hour)}:${_twoDigits(wallClock.minute)}';
}

String todayAsParisCalendarDate([DateTime? now]) => _calendarDateOfWallClock(parisWallClockOf(now ?? DateTime.now()));

String formatUtcDayNumber(int dayNumber) {
  final day = DateTime.fromMillisecondsSinceEpoch(dayNumber * Duration.millisecondsPerDay, isUtc: true);
  return '${_twoDigits(day.day)}/${_twoDigits(day.month)}/${day.year}';
}

int dayNumberOfCalendarDate(String calendarDate) =>
    DateTime.parse('${calendarDate}T00:00:00Z').millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
