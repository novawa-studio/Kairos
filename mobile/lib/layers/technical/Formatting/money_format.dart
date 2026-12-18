import 'package:intl/intl.dart';

final NumberFormat _euroFormat = NumberFormat.currency(locale: 'fr_FR', symbol: '€', decimalDigits: 2);
final NumberFormat _percentFormat = NumberFormat.decimalPercentPattern(locale: 'fr_FR', decimalDigits: 1);
final RegExp _typedEuroPattern = RegExp(r'^(\d+)(?:[.,](\d{1,2}))?$');

String formatEuros(int cents) => _euroFormat.format(cents / 100);

String formatSignedEuros(int cents) => cents > 0 ? '+${formatEuros(cents)}' : formatEuros(cents);

String formatSignedPercent(double ratio) {
  final roundedPermille = (ratio * 1000).round();
  final formatted = _percentFormat.format(roundedPermille.abs() / 1000);
  return switch (roundedPermille) {
    > 0 => '+$formatted',
    < 0 => '-$formatted',
    _ => formatted,
  };
}

int? parseEuroInput(String typedAmount) {
  final compactAmount = typedAmount.replaceAll(RegExp(r'[\s\u00a0\u202f€]'), '');
  final amountMatch = _typedEuroPattern.firstMatch(compactAmount);
  if (amountMatch == null) {
    return null;
  }
  final wholeEuros = int.parse(amountMatch.group(1)!);
  final fractionCents = int.parse((amountMatch.group(2) ?? '').padRight(2, '0'));
  return wholeEuros * 100 + fractionCents;
}

String formatEuroInput(int cents) => '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
