import 'package:kairos/layers/technical/Formatting/money_format.dart';

class ManualPriceSourceOption {
  const ManualPriceSourceOption({required this.code, required this.label});

  final String code;
  final String label;
}

const List<ManualPriceSourceOption> manualPriceSourceOptions = [
  ManualPriceSourceOption(code: 'vinted', label: 'Vinted'),
  ManualPriceSourceOption(code: 'leboncoin', label: 'Leboncoin'),
  ManualPriceSourceOption(code: 'other', label: 'Autre'),
];

class ManualPriceFormValues {
  const ManualPriceFormValues({
    required this.source,
    required this.condition,
    required this.isGradedCard,
    required this.gradingCompany,
    required this.grade,
    required this.priceText,
    required this.observedOn,
    required this.url,
  });

  final String source;
  final String condition;
  final bool isGradedCard;
  final String gradingCompany;
  final String grade;
  final String priceText;
  final String observedOn;
  final String url;
}

sealed class ManualPriceBodyOutcome {
  const ManualPriceBodyOutcome();
}

class ManualPriceBody extends ManualPriceBodyOutcome {
  const ManualPriceBody(this.body);

  final Map<String, Object?> body;
}

class ManualPriceRefusal extends ManualPriceBodyOutcome {
  const ManualPriceRefusal(this.message);

  final String message;
}

ManualPriceBodyOutcome buildManualPriceBody(ManualPriceFormValues values, String todayCalendarDate) {
  final priceCents = parseEuroInput(values.priceText);
  if (priceCents == null || priceCents == 0) {
    return const ManualPriceRefusal('Le prix est invalide.');
  }
  if (values.observedOn.isEmpty) {
    return const ManualPriceRefusal('La date est obligatoire.');
  }
  if (values.observedOn.compareTo(todayCalendarDate) > 0) {
    return const ManualPriceRefusal('La date ne peut pas être dans le futur.');
  }
  final gradingCompany = values.gradingCompany.trim();
  final grade = values.grade.trim();
  if (values.isGradedCard && (gradingCompany.isEmpty || grade.isEmpty)) {
    return const ManualPriceRefusal('Société de gradation et note obligatoires.');
  }
  final trimmedUrl = values.url.trim();
  return ManualPriceBody({
    'source': values.source,
    'kairosCondition': values.condition,
    'priceCents': priceCents,
    'observedOn': values.observedOn,
    if (trimmedUrl.isNotEmpty) 'url': trimmedUrl,
    if (values.isGradedCard) ...{'gradingCompany': gradingCompany, 'grade': grade},
  });
}
