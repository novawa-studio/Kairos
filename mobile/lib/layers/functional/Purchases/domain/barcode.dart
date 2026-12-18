const List<int> _supportedBarcodeLengths = [8, 12, 13, 14];
final RegExp _digitsOnly = RegExp(r'^\d+$');

bool _hasValidCheckDigit(String digits) {
  final bodyDigits = digits.substring(0, digits.length - 1).split('').reversed.toList();
  var weightedSum = 0;
  for (final (position, bodyDigit) in bodyDigits.indexed) {
    weightedSum += int.parse(bodyDigit) * (position.isEven ? 3 : 1);
  }
  return (10 - weightedSum % 10) % 10 == int.parse(digits.substring(digits.length - 1));
}

String? _expandUpcEToUpcA(String upcE) {
  final numberSystem = upcE[0];
  if (numberSystem != '0' && numberSystem != '1') {
    return null;
  }
  final first = upcE[1];
  final second = upcE[2];
  final third = upcE[3];
  final fourth = upcE[4];
  final fifth = upcE[5];
  final lastCodeDigit = upcE[6];
  final upcABody = switch (lastCodeDigit) {
    '0' || '1' || '2' => '$first$second${lastCodeDigit}0000$third$fourth$fifth',
    '3' => '$first$second${third}00000$fourth$fifth',
    '4' => '$first$second$third${fourth}00000$fifth',
    _ => null,
  };
  if (upcABody == null) {
    return null;
  }
  final upcA = '$numberSystem$upcABody${upcE[7]}';
  return _hasValidCheckDigit(upcA) ? upcA : null;
}

String? normalizeBarcode(String rawBarcode) {
  final digits = rawBarcode.trim();
  if (!_digitsOnly.hasMatch(digits) || !_supportedBarcodeLengths.contains(digits.length)) {
    return null;
  }
  if (digits.length == 8 && !_hasValidCheckDigit(digits)) {
    final upcA = _expandUpcEToUpcA(digits);
    return upcA == null ? null : '0$upcA';
  }
  if (!_hasValidCheckDigit(digits)) {
    return null;
  }
  return digits.length == 12 ? '0$digits' : digits;
}
