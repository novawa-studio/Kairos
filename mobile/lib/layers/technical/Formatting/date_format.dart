import 'package:intl/intl.dart';

final DateFormat _calendarDateDisplay = DateFormat('dd/MM/yyyy', 'fr_FR');
final DateFormat _calendarDateValue = DateFormat('yyyy-MM-dd');
final DateFormat _dateTimeDisplay = DateFormat("dd/MM/yyyy 'à' HH:mm", 'fr_FR');

String calendarDateOf(DateTime moment) => _calendarDateValue.format(moment.toLocal());

String todayAsCalendarDate([DateTime? now]) => calendarDateOf(now ?? DateTime.now());

DateTime parseCalendarDate(String calendarDate) => DateTime.parse(calendarDate);

String formatCalendarDate(String calendarDate) {
  final parsedDate = DateTime.tryParse(calendarDate);
  return parsedDate == null ? calendarDate : _calendarDateDisplay.format(parsedDate);
}

String formatInstantAsDate(String isoInstant) {
  final parsedInstant = DateTime.tryParse(isoInstant);
  return parsedInstant == null ? isoInstant : _calendarDateDisplay.format(parsedInstant.toLocal());
}

String formatInstantAsDateTime(String isoInstant) {
  final parsedInstant = DateTime.tryParse(isoInstant);
  return parsedInstant == null ? isoInstant : _dateTimeDisplay.format(parsedInstant.toLocal());
}
