import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_item_screen.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';

import '../../../../support/kairos_test_harness.dart';
import '../support/stock_item_json.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Object? stockItemAnswer(RecordedRequest request, Map<String, Object?> stockItem, {Object? Function(RecordedRequest request)? mutation}) =>
    switch ((request.method, request.path)) {
      ('GET', '/api/locations') => [
          {'id': 'location-1', 'ownerId': 'member-id', 'label': 'Cave', 'createdAt': '2026-12-01T10:00:00.000Z'},
          {'id': 'location-2', 'ownerId': 'member-id', 'label': 'Grenier', 'createdAt': '2026-12-01T10:00:00.000Z'},
        ],
      ('GET', '/api/stock-items/grading-companies') => ['CGC', 'PSA'],
      ('GET', '/api/products/p1/changes') => [
          {
            'id': 'change-1',
            'productId': 'p1',
            'subject': 'product',
            'userId': 'member-id',
            'fieldName': '*',
            'previousValue': null,
            'newValue': {'name': 'Coffret'},
            'revertedChangeId': null,
            'changedAt': '2026-11-02T10:00:00.000Z',
          },
        ],
      ('GET', _) => stockItem,
      _ => mutation?.call(request),
    };

void main() {
  testWidgets('shows the unit, links to its prices and to its sale', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(
          request,
          stockItemJson(id: 'item-1', productId: 'p1', locationId: 'location-1', notes: 'Rayure', purchaseStockItemCount: 2),
        ));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);

    expect(find.text('Coffret Dracaufeu'), findsOneWidget);
    expect(find.text('Prix d’achat 40,00\u00a0€'), findsOneWidget);
    expect(find.text('neuf scellé'), findsWidgets);
    expect(find.text('en stock'), findsWidgets);
    expect(find.text('Cave'), findsWidgets);
    expect(find.text('Rayure'), findsWidgets);
    expect(find.text('Marquer comme reçu'), findsNothing);
    expect(find.text('Création du produit'), findsOneWidget);
    expect(find.text('2026-11-02 · — → {"name":"Coffret"}'), findsOneWidget);

    await tester.tap(find.text('Voir les prix'));
    await tester.pumpAndSettle();
    expect(find.text('page /produits/p1?condition=sealed-new'), findsOneWidget);
  });

  testWidgets('opens the sale form preselected with the unit', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(request, stockItemJson(id: 'item-1', productId: 'p1')));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);
    await tester.tap(find.text('Vendre'));
    await tester.pumpAndSettle();

    expect(find.text('page /ventes/nouvelle?exemplaires=item-1'), findsOneWidget);
  });

  testWidgets('saves the edited unit and reloads it', (tester) async {
    useTallScreen(tester);
    var storedStockItem = stockItemJson(id: 'item-1', productId: 'p1', locationId: 'location-1');
    final server = FakeKairosServer((request) => stockItemAnswer(request, storedStockItem, mutation: (request) {
          storedStockItem = stockItemJson(id: 'item-1', productId: 'p1', locationId: 'location-2', notes: 'Boîte abîmée', condition: 'sealed-damaged-box');
          return storedStockItem;
        }));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);
    await tester.tap(find.text('neuf scellé').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('neuf boîte abîmée').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cave').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grenier').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Notes'), 'Boîte abîmée');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('PATCH', '/api/stock-items/item-1').single.body, {
      'condition': 'sealed-damaged-box',
      'locationId': 'location-2',
      'notes': 'Boîte abîmée',
    });
    expect(server.requestsTo('GET', '/api/stock-items/item-1').length, 2);
    expect(find.text('Grenier'), findsWidgets);
  });

  testWidgets('edits the grading of a graded card and shows the refusal', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(
          request,
          stockItemJson(
            id: 'item-1',
            productId: 'p1',
            productCategory: 'graded-card',
            condition: 'graded',
            gradingCompany: 'PSA',
            grade: '10',
          ),
          mutation: (request) => const FakeApiResponse(422, 'Société de gradation et note requises pour une carte gradée'),
        ));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);

    expect(find.text('PSA 10'), findsOneWidget);
    expect(find.text('Numéro de certificat'), findsNWidgets(2));
    await tester.enterText(find.widgetWithText(TextField, 'Note'), ' ');
    await tester.enterText(find.widgetWithText(TextField, 'Numéro de certificat'), ' 12345 ');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('PATCH', '/api/stock-items/item-1').single.body, {
      'condition': 'graded',
      'locationId': null,
      'notes': null,
      'gradingCompany': 'PSA',
      'grade': null,
      'certificateNumber': '12345',
    });
    expect(find.text('Société de gradation et note requises pour une carte gradée'), findsOneWidget);
  });

  testWidgets('marks a unit in transit as received today', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(
          request,
          stockItemJson(id: 'item-1', productId: 'p1', status: 'in-transit'),
          mutation: (request) => const FakeApiResponse(422, 'La réception ne peut pas précéder l’achat'),
        ));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);
    expect(find.text('Vendre'), findsNothing);
    await tester.tap(find.text('Marquer comme reçu'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/stock-items/item-1/receive').single.body, {'receivedOn': todayAsCalendarDate()});
    expect(find.text('La réception ne peut pas précéder l’achat'), findsOneWidget);
  });

  testWidgets('cancels the purchase after confirmation and goes back to the stock', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(request, stockItemJson(id: 'item-1', productId: 'p1', purchaseStockItemCount: 3)));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);
    await tester.tap(find.widgetWithText(TextButton, 'Annuler l’achat'));
    await tester.pumpAndSettle();

    expect(find.text('Annuler l’achat ?'), findsOneWidget);
    expect(find.textContaining('Cet achat et ses 3 exemplaires seront supprimés'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler l’achat'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('DELETE', '/api/purchases/purchase-1').length, 1);
    expect(find.text('page /stock'), findsOneWidget);
  });

  testWidgets('keeps the cancellation dialog open when the purchase cannot be cancelled', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => stockItemAnswer(
          request,
          stockItemJson(id: 'item-1', productId: 'p1'),
          mutation: (request) => const FakeApiResponse(409, 'Un exemplaire de cet achat est vendu'),
        ));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);
    await tester.tap(find.widgetWithText(TextButton, 'Annuler l’achat'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cet achat et son exemplaire seront supprimés'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Annuler l’achat'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Un exemplaire de cet achat est vendu'), findsOneWidget);
  });

  testWidgets('says when the unit does not exist', (tester) async {
    final server = FakeKairosServer((request) => request.path == '/api/stock-items/missing' ? const FakeApiResponse(404, 'Introuvable') : <Object>[]);

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'missing'), server: server);

    expect(find.text('Exemplaire introuvable.'), findsOneWidget);
  });

  testWidgets('tolerates an unavailable product journal', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => request.path == '/api/products/p9/changes'
        ? const FakeApiResponse(500, 'Erreur')
        : stockItemAnswer(request, stockItemJson(id: 'item-1', productId: 'p9')));

    await pumpKairosScreen(tester, const StockItemScreen(stockItemId: 'item-1'), server: server);

    expect(find.text('Journal indisponible pour le moment.'), findsOneWidget);
  });
}
