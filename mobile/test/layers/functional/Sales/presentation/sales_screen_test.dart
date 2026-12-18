import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/presentation/sales_screen.dart';

import '../../../../support/kairos_test_harness.dart';

Map<String, Object?> saleJson({String id = 'sale-1', String? trackingReference, int netProfitCents = 1250}) => {
      'id': id,
      'ownerId': 'member-id',
      'soldOn': '2026-12-10',
      'platform': 'Vinted',
      'buyerPersonId': null,
      'totalPriceCents': 4500,
      'shippingIncluded': false,
      'shippingCostCents': 0,
      'platformFeesCents': 0,
      'packagingCostCents': 0,
      'trackingReference': trackingReference,
      'deliveredOn': null,
      'createdAt': '2026-12-10T10:00:00.000Z',
      'saleNetCents': 4500,
      'netProfitCents': netProfitCents,
      'items': [
        {'saleId': id, 'stockItemId': 'a', 'allocatedSaleCents': 2250, 'productName': 'Coffret', 'allocatedPurchaseCents': 1500, 'netProfitCents': 750},
        {'saleId': id, 'stockItemId': 'b', 'allocatedSaleCents': 2250, 'productName': 'Coffret', 'allocatedPurchaseCents': 1750, 'netProfitCents': 500},
      ],
    };

void main() {
  testWidgets('lists the sales and cancels one after confirmation', (tester) async {
    final storedSales = [saleJson(trackingReference: '6A123')];
    final server = FakeKairosServer((request) {
      if (request.method == 'DELETE') {
        storedSales.clear();
        return null;
      }
      return storedSales;
    });

    await pumpKairosScreen(tester, const SalesScreen(), server: server);

    expect(find.text('Vinted · 2026-12-10'), findsOneWidget);
    expect(find.text('2 × Coffret'), findsOneWidget);
    expect(find.text('2 exemplaire(s) · 45,00\u00a0€'), findsOneWidget);
    expect(find.text('+12,50\u00a0€'), findsOneWidget);
    expect(find.text('6A123'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Annuler la vente'));
    await tester.pumpAndSettle();

    expect(find.text('Annuler la vente ?'), findsOneWidget);
    expect(find.textContaining('Ses 2 exemplaires repasseront en stock'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler la vente'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('DELETE', '/api/sales/sale-1').length, 1);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Aucune vente pour le moment.'), findsOneWidget);
  });

  testWidgets('keeps the confirmation open with the refusal', (tester) async {
    final server = FakeKairosServer((request) =>
        request.method == 'DELETE' ? const FakeApiResponse(409, 'Une dette liée à cette vente est soldée') : [saleJson()]);

    await pumpKairosScreen(tester, const SalesScreen(), server: server);
    await tester.tap(find.widgetWithText(TextButton, 'Annuler la vente'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler la vente'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Une dette liée à cette vente est soldée'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Retour'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('opens the new sale form', (tester) async {
    final server = FakeKairosServer((request) => <Object>[]);

    await pumpKairosScreen(tester, const SalesScreen(), server: server);
    await tester.tap(find.widgetWithText(FilledButton, 'Nouvelle vente'));
    await tester.pumpAndSettle();

    expect(find.text('page /ventes/nouvelle'), findsOneWidget);
  });
}
