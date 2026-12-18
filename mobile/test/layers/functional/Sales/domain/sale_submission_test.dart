import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_submission.dart';

SaleSubmissionInput saleInput({
  List<String> stockItemIds = const ['a'],
  String platform = 'Vinted',
  String totalPriceText = '45',
  String shippingCostText = '',
  String platformFeesText = '',
  String packagingCostText = '',
  bool isNotYetPaid = false,
  String? buyerPersonId,
  String trackingReference = '',
}) =>
    SaleSubmissionInput(
      soldOn: '2026-12-18',
      platform: platform,
      buyerPersonId: buyerPersonId,
      totalPriceText: totalPriceText,
      isShippingIncluded: true,
      shippingCostText: shippingCostText,
      platformFeesText: platformFeesText,
      packagingCostText: packagingCostText,
      trackingReference: trackingReference,
      stockItemIds: stockItemIds,
      isNotYetPaid: isNotYetPaid,
    );

void main() {
  test('summarises the positive extras with a capital first letter', () {
    expect(summarizeSaleExtras(platformFeesText: '1,2', packagingCostText: '0,50', shippingCostText: '3'),
        'Frais 1,20\u00a0€ · emballage 0,50\u00a0€ · port 3,00\u00a0€');
    expect(summarizeSaleExtras(platformFeesText: '0', packagingCostText: 'x', shippingCostText: '3'), 'Port 3,00\u00a0€');
    expect(summarizeSaleExtras(platformFeesText: '', packagingCostText: '', shippingCostText: ''), '');
  });

  test('validates the sale in the web order', () {
    expect(validateSaleInput(saleInput(stockItemIds: const [], platform: '')), 'Sélectionnez au moins un exemplaire.');
    expect(validateSaleInput(saleInput(platform: ' ', totalPriceText: '')), 'La plateforme est obligatoire.');
    expect(validateSaleInput(saleInput(totalPriceText: '')), 'Le prix total est invalide.');
    expect(validateSaleInput(saleInput(shippingCostText: 'x')), 'Les frais de port sont invalides.');
    expect(validateSaleInput(saleInput(platformFeesText: '-1')), 'Les frais de plateforme sont invalides.');
    expect(validateSaleInput(saleInput(packagingCostText: '1,234')), 'Le coût d’emballage est invalide.');
    expect(validateSaleInput(saleInput(isNotYetPaid: true)), 'Choisissez l’acheteur pour enregistrer la dette.');
    expect(validateSaleInput(saleInput(isNotYetPaid: true, buyerPersonId: 'person-1')), '');
  });

  test('builds the sale and debt bodies', () {
    final input = saleInput(platform: ' Vinted ', totalPriceText: '45,5', platformFeesText: '2', trackingReference: '  ', buyerPersonId: 'person-1');

    expect(input.toSaleBody(), {
      'soldOn': '2026-12-18',
      'platform': 'Vinted',
      'buyerPersonId': 'person-1',
      'totalPriceCents': 4550,
      'shippingIncluded': true,
      'shippingCostCents': 0,
      'platformFeesCents': 200,
      'packagingCostCents': 0,
      'trackingReference': null,
      'stockItemIds': ['a'],
    });
    expect(input.toDebtBody(saleId: 'sale-1', createdTotalPriceCents: 4550), {
      'personId': 'person-1',
      'amountCents': 4550,
      'direction': 'owed-to-me',
      'reason': 'Vente non encore payée',
      'saleId': 'sale-1',
      'createdOn': '2026-12-18',
    });
    expect(
      describeDebtCreationFailure('Introuvable'),
      'La vente est enregistrée, mais la dette n’a pas pu être créée : Introuvable Réessayez pour la créer.',
    );
  });
}
