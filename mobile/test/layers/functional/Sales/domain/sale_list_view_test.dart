import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_list_view.dart';

void main() {
  test('counts the sold products in order of first appearance', () {
    expect(describeSoldProducts(['Coffret', 'Display', 'Coffret']), '2 × Coffret · Display');
    expect(describeSoldProducts(const []), '');
  });

  test('warns about the sale cancellation', () {
    expect(
      describeSaleCancellation(1),
      'Cette vente sera supprimée. Son exemplaire repassera en stock et les dettes non soldées liées à cette vente seront supprimées. '
      'L’annulation est refusée si une dette liée est soldée.',
    );
    expect(describeSaleCancellation(2), startsWith('Cette vente sera supprimée. Ses 2 exemplaires repasseront en stock et'));
  });

  test('describes a sale card', () {
    final sale = SaleSummary.fromJson(const {
      'id': 'sale-1',
      'soldOn': '2026-12-10',
      'platform': 'Vinted',
      'totalPriceCents': 4550,
      'trackingReference': null,
      'deliveredOn': null,
      'saleNetCents': 4000,
      'netProfitCents': 1000,
      'items': [
        {'saleId': 'sale-1', 'stockItemId': 'a', 'productName': 'Coffret', 'netProfitCents': 500},
        {'saleId': 'sale-1', 'stockItemId': 'b', 'productName': 'Coffret', 'netProfitCents': 500},
      ],
    });

    expect(describeSaleHeadline(sale), 'Vinted · 2026-12-10');
    expect(describeSaleProducts(sale), '2 × Coffret');
    expect(describeSaleQuantity(sale), '2 exemplaire(s) · 45,50\u00a0€');
  });
}
