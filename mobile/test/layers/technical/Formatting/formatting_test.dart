import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

String withPlainSpaces(String text) => text.replaceAll(RegExp('[\u00a0\u202f]'), ' ');

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('formats cents as French euros', () {
    expect(withPlainSpaces(formatEuros(123456)), '1 234,56 €');
    expect(withPlainSpaces(formatSignedEuros(500)), '+5,00 €');
    expect(withPlainSpaces(formatSignedEuros(-500)), '-5,00 €');
    expect(withPlainSpaces(formatSignedPercent(0.125)), '+12,5 %');
    expect(withPlainSpaces(formatSignedPercent(-0.0349)), '-3,5 %');
    expect(withPlainSpaces(formatSignedPercent(0.00004)), '0,0 %');
    expect(withPlainSpaces(formatSignedPercent(-0.00004)), '0,0 %');
  });

  test('reads typed euro amounts', () {
    expect(parseEuroInput('12'), 1200);
    expect(parseEuroInput('12,5'), 1250);
    expect(parseEuroInput('12.05 €'), 1205);
    expect(parseEuroInput('1 234,56'), 123456);
    expect(parseEuroInput('12,345'), isNull);
    expect(parseEuroInput('abc'), isNull);
    expect(formatEuroInput(1205), '12,05');
  });

  test('pluralizes French words and builds initials', () {
    expect(pluralizeFrench(1, 'exemplaire'), '1 exemplaire');
    expect(pluralizeFrench(2, 'exemplaire'), '2 exemplaires');
    expect(pluralizeFrench(0, 'lot'), '0 lot');
    expect(describeUserInitials('  noé zimmer  martin '), 'NZ');
    expect(describeUserInitials(''), '?');
  });

  test('folds accents and case for searches', () {
    expect(foldAccentsAndCase('Évoli Écarlate'), 'evoli ecarlate');
  });

  test('formats calendar dates as day, month, year', () {
    expect(formatCalendarDate('2026-01-05'), '05/01/2026');
    expect(todayAsCalendarDate(DateTime(2026, 12, 18, 23, 30)), '2026-12-18');
  });
}
