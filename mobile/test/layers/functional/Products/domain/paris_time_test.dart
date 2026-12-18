import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';

void main() {
  test('applies the winter and summer offsets of Paris', () {
    expect(parisOffsetAt(DateTime.utc(2026, 1, 15)), const Duration(hours: 1));
    expect(parisOffsetAt(DateTime.utc(2026, 7, 15)), const Duration(hours: 2));
    expect(parisOffsetAt(DateTime.utc(2026, 3, 29, 0, 59)), const Duration(hours: 1));
    expect(parisOffsetAt(DateTime.utc(2026, 3, 29, 1)), const Duration(hours: 2));
    expect(parisOffsetAt(DateTime.utc(2026, 10, 25, 0, 59)), const Duration(hours: 2));
    expect(parisOffsetAt(DateTime.utc(2026, 10, 25, 1)), const Duration(hours: 1));
  });

  test('formats instants on the Paris wall clock', () {
    expect(formatParisDate('2026-12-31T23:30:00Z'), '01/01/2027');
    expect(formatParisDateTime('2026-07-01T10:05:00Z'), '01/07/2026 12:05');
    expect(formatParisDate('not a date'), 'not a date');
  });

  test('gives today in Paris and day numbers of calendar dates', () {
    expect(todayAsParisCalendarDate(DateTime.utc(2026, 12, 18, 23, 30)), '2026-12-19');
    expect(formatUtcDayNumber(dayNumberOfCalendarDate('2026-12-18')), '18/12/2026');
  });
}
