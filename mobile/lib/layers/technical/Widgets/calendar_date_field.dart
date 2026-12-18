import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';

DateTime? _dayOf(String? calendarDate) {
  final parsedDate = calendarDate == null ? null : DateTime.tryParse(calendarDate);
  return parsedDate == null ? null : DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
}

class CalendarDateField extends StatelessWidget {
  const CalendarDateField({
    super.key,
    required this.label,
    required this.calendarDate,
    required this.onChanged,
    this.earliestDate,
    this.latestDate,
    this.errorText,
    this.enabled = true,
  });

  final String label;
  final String calendarDate;
  final ValueChanged<String> onChanged;
  final String? earliestDate;
  final String? latestDate;
  final String? errorText;
  final bool enabled;

  Future<void> _pickDate(BuildContext context) async {
    final latestDay = _dayOf(latestDate) ?? DateTime(2100, 12, 31);
    final requestedEarliestDay = _dayOf(earliestDate) ?? DateTime(2000);
    final earliestDay = requestedEarliestDay.isAfter(latestDay) ? latestDay : requestedEarliestDay;
    final chosenDay = _dayOf(calendarDate) ?? latestDay;
    final initialDay = chosenDay.isBefore(earliestDay) ? earliestDay : (chosenDay.isAfter(latestDay) ? latestDay : chosenDay);
    final pickedDay = await showDatePicker(context: context, initialDate: initialDay, firstDate: earliestDay, lastDate: latestDay);
    if (pickedDay != null) {
      onChanged(calendarDateOf(pickedDay));
    }
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: enabled ? () => _pickDate(context) : null,
        borderRadius: BorderRadius.circular(10),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            errorText: errorText,
            enabled: enabled,
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
          child: Text(calendarDate.isEmpty ? '' : formatCalendarDate(calendarDate)),
        ),
      );
}
