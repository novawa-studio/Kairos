import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/presentation/new_sale_screen.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';

import '../../../../support/kairos_test_harness.dart';
import '../../Stock/support/stock_item_json.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class NewSaleServer {
  NewSaleServer({this.debtFailure});

  final FakeApiResponse? debtFailure;
  late final FakeKairosServer server = FakeKairosServer(_answer);

  Object? _answer(RecordedRequest request) => switch ((request.method, request.path)) {
        ('GET', '/api/stock-items') => [
            stockItemJson(id: 'a', productId: 'p1', productName: 'Coffret', allocatedPurchaseCents: 1000, purchasedOn: '2026-10-01'),
            stockItemJson(id: 'b', productId: 'p1', productName: 'Coffret', allocatedPurchaseCents: 1500, purchasedOn: '2026-11-01'),
            stockItemJson(id: 'c', productId: 'p2', productName: 'Display', allocatedPurchaseCents: 2000),
          ],
        ('GET', '/api/persons') => [
            {'id': 'person-1', 'ownerId': 'member-id', 'name': 'Camille', 'createdAt': '2026-12-01T10:00:00.000Z'},
          ],
        ('GET', '/api/platform-fee-rates') => [
            {'id': 'rate-1', 'platform': 'Vinted', 'feeBasisPoints': 500, 'fixedFeeCents': 70},
          ],
        ('GET', '/api/sales/latest-packaging-cost') => {'packagingCostCents': 80},
        ('POST', '/api/sales') => {
            'sale': {'id': 'sale-9'},
            'saleItems': <Object>[],
          },
        ('POST', '/api/debts') => debtFailure ?? <String, Object?>{'id': 'debt-1'},
        _ => const FakeApiResponse(404, 'Introuvable'),
      };
}

Finder fieldLabelled(String label) => find.widgetWithText(TextField, label);

void main() {
  testWidgets('preselects the units, prefills the fees and packaging, previews the profit and records the sale', (tester) async {
    useTallScreen(tester);
    final newSaleServer = NewSaleServer();

    await pumpKairosScreen(
      tester,
      const NewSaleScreen(queryParameters: {'exemplaires': 'a,c,zz'}),
      server: newSaleServer.server,
    );

    expect(newSaleServer.server.requestsTo('GET', '/api/stock-items').single.query, {'status': ['in-stock']});
    expect(find.text('Coffret · neuf scellé'), findsOneWidget);
    expect(find.text('Display · neuf scellé'), findsOneWidget);
    expect(find.text('Coût d’achat : 30,00\u00a0€'), findsOneWidget);
    expect(find.text('Emballage 0,80\u00a0€'), findsOneWidget);

    await tester.enterText(fieldLabelled('Prix total'), '50');
    await tester.enterText(fieldLabelled('Plateforme'), 'vinted');
    await tester.pumpAndSettle();

    expect(find.text('Frais 3,20\u00a0€ · emballage 0,80\u00a0€'), findsOneWidget);
    expect(find.text('Net de la vente : 46,00\u00a0€'), findsOneWidget);
    expect(find.text('Bénéfice net : 16,00\u00a0€'), findsOneWidget);

    await tester.tap(find.text('Plus d’options'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fieldLabelled('Frais de plateforme')).controller!.text, '3,20');
    await tester.enterText(fieldLabelled('Frais de plateforme'), '3');
    await tester.enterText(fieldLabelled('Prix total'), '60');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fieldLabelled('Frais de plateforme')).controller!.text, '3');

    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer la vente'));
    await tester.pumpAndSettle();

    expect(newSaleServer.server.requestsTo('POST', '/api/sales').single.body, {
      'soldOn': todayAsCalendarDate(),
      'platform': 'vinted',
      'buyerPersonId': null,
      'totalPriceCents': 6000,
      'shippingIncluded': false,
      'shippingCostCents': 0,
      'platformFeesCents': 300,
      'packagingCostCents': 80,
      'trackingReference': null,
      'stockItemIds': ['a', 'c'],
    });
    expect(newSaleServer.server.requestsTo('POST', '/api/debts'), isEmpty);
    expect(find.text('page /ventes'), findsOneWidget);
  });

  testWidgets('steps the units of a group and adds a group from the stock picker', (tester) async {
    useTallScreen(tester);
    final newSaleServer = NewSaleServer();

    await pumpKairosScreen(tester, const NewSaleScreen(queryParameters: {'exemplaires': 'b'}), server: newSaleServer.server);

    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.remove)).onPressed, isNull);
    await tester.tap(find.byTooltip('Un exemplaire de plus de Coffret · neuf scellé'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Coût d’achat : 25,00\u00a0€'), findsOneWidget);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.add)).onPressed, isNull);

    await tester.tap(find.byTooltip('Un exemplaire de moins de Coffret · neuf scellé'));
    await tester.pumpAndSettle();
    expect(find.text('Coût d’achat : 15,00\u00a0€'), findsOneWidget);

    await tester.tap(find.text('Ajouter un exemplaire'));
    await tester.pumpAndSettle();
    expect(find.text('1 en stock'), findsNWidgets(2));
    await tester.enterText(find.widgetWithText(TextField, 'Ajouter un exemplaire'), 'displ');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display · neuf scellé'));
    await tester.pumpAndSettle();

    expect(find.text('Coût d’achat : 35,00\u00a0€'), findsOneWidget);
    await tester.tap(find.byTooltip('Retirer Coffret · neuf scellé'));
    await tester.pumpAndSettle();
    expect(find.text('Coût d’achat : 20,00\u00a0€'), findsOneWidget);
  });

  testWidgets('validates before sending anything', (tester) async {
    useTallScreen(tester);
    final newSaleServer = NewSaleServer();

    await pumpKairosScreen(tester, const NewSaleScreen(), server: newSaleServer.server);
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer la vente'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionnez au moins un exemplaire.'), findsOneWidget);

    await tester.tap(find.text('Ajouter un exemplaire'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Display · neuf scellé'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer la vente'));
    await tester.pumpAndSettle();

    expect(find.text('La plateforme est obligatoire.'), findsOneWidget);
    expect(newSaleServer.server.requestsTo('POST', '/api/sales'), isEmpty);
  });

  testWidgets('locks the recorded sale when the debt fails and retries only the debt', (tester) async {
    useTallScreen(tester);
    final newSaleServer = NewSaleServer(debtFailure: const FakeApiResponse(404, 'Introuvable'));

    await pumpKairosScreen(tester, const NewSaleScreen(queryParameters: {'exemplaires': 'c'}), server: newSaleServer.server);
    await tester.enterText(fieldLabelled('Prix total'), '30');
    await tester.enterText(fieldLabelled('Plateforme'), 'Main propre');
    await tester.tap(find.text('Pas encore payé'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Acheteur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camille').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer la vente'));
    await tester.pumpAndSettle();

    expect(find.text('La vente est enregistrée, mais la dette n’a pas pu être créée : Introuvable Réessayez pour la créer.'), findsOneWidget);
    expect(find.text('Vente enregistrée — seule la dette reste à créer.'), findsOneWidget);
    expect(newSaleServer.server.requestsTo('POST', '/api/debts').single.body, {
      'personId': 'person-1',
      'amountCents': 3000,
      'direction': 'owed-to-me',
      'reason': 'Vente non encore payée',
      'saleId': 'sale-9',
      'createdOn': todayAsCalendarDate(),
    });

    await tester.tap(find.widgetWithText(FilledButton, 'Réessayer de créer la dette'));
    await tester.pumpAndSettle();

    expect(newSaleServer.server.requestsTo('POST', '/api/sales').length, 1);
    expect(newSaleServer.server.requestsTo('POST', '/api/debts').length, 2);
  });
}
