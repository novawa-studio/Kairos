import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/manual_price_body.dart';

ManualPriceFormValues formValuesOf({
  String priceText = '12,50',
  String observedOn = '2026-12-18',
  bool isGradedCard = false,
  String gradingCompany = '',
  String grade = '',
  String url = '',
}) =>
    ManualPriceFormValues(
      source: 'vinted',
      condition: isGradedCard ? 'graded' : 'sealed-new',
      isGradedCard: isGradedCard,
      gradingCompany: gradingCompany,
      grade: grade,
      priceText: priceText,
      observedOn: observedOn,
      url: url,
    );

String? refusalOf(ManualPriceBodyOutcome outcome) => switch (outcome) {
      ManualPriceRefusal(:final message) => message,
      ManualPriceBody() => null,
    };

void main() {
  test('refuses invalid values', () {
    expect(refusalOf(buildManualPriceBody(formValuesOf(priceText: '0'), '2026-12-18')), 'Le prix est invalide.');
    expect(refusalOf(buildManualPriceBody(formValuesOf(observedOn: ''), '2026-12-18')), 'La date est obligatoire.');
    expect(refusalOf(buildManualPriceBody(formValuesOf(observedOn: '2026-12-19'), '2026-12-18')), 'La date ne peut pas être dans le futur.');
    expect(
      refusalOf(buildManualPriceBody(formValuesOf(isGradedCard: true, gradingCompany: 'PSA'), '2026-12-18')),
      'Société de gradation et note obligatoires.',
    );
  });

  test('builds the body with the optional link and grading', () {
    final outcome = buildManualPriceBody(formValuesOf(url: ' https://vinted.fr/a '), '2026-12-18');
    expect((outcome as ManualPriceBody).body, {
      'source': 'vinted',
      'kairosCondition': 'sealed-new',
      'priceCents': 1250,
      'observedOn': '2026-12-18',
      'url': 'https://vinted.fr/a',
    });
    final gradedOutcome = buildManualPriceBody(formValuesOf(isGradedCard: true, gradingCompany: ' PSA ', grade: '10'), '2026-12-18');
    expect((gradedOutcome as ManualPriceBody).body, {
      'source': 'vinted',
      'kairosCondition': 'graded',
      'priceCents': 1250,
      'observedOn': '2026-12-18',
      'gradingCompany': 'PSA',
      'grade': '10',
    });
  });
}
