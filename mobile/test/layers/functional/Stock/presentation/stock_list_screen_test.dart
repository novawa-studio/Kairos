import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_list_screen.dart';

import '../../../../support/kairos_test_harness.dart';
import '../support/stock_item_json.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

class StockServer {
  StockServer({this.refreshAnswer = const {'queuedProductCount': 2}});

  final Object refreshAnswer;
  late final FakeKairosServer server = FakeKairosServer(_answer);

  final List<Map<String, Object?>> stockItems = [
    stockItemJson(id: 'a', productId: 'p1', productName: 'Coffret Dracaufeu', locationId: 'location-1', allocatedPurchaseCents: 1000),
    stockItemJson(id: 'b', productId: 'p1', productName: 'Coffret Dracaufeu', allocatedPurchaseCents: 2000, purchasedOn: '2026-11-20'),
    stockItemJson(id: 'c', productId: 'p2', productName: 'Peluche Évoli', productCategory: 'toy', condition: 'good', status: 'in-transit'),
  ];

  Object? _answer(RecordedRequest request) => switch ((request.method, request.path)) {
        ('GET', '/api/stock-items') => [
            for (final stockItem in stockItems)
              if (request.query['category'] == null || request.query['category']!.single == stockItem['productCategory']) stockItem,
          ],
        ('GET', '/api/locations') => [
            {'id': 'location-1', 'ownerId': 'member-id', 'label': 'Cave', 'createdAt': '2026-12-01T10:00:00.000Z'},
            {'id': 'location-2', 'ownerId': 'member-id', 'label': 'Grenier', 'createdAt': '2026-12-01T10:00:00.000Z'},
          ],
        ('GET', '/api/stock/value') => stockValueJson([valuedItemJson('a', 1500), valuedItemJson('b', 2600), valuedItemJson('c', null)]),
        ('POST', '/api/stock/refresh-prices') => refreshAnswer,
        ('PATCH', '/api/stock-items') => <Object>[],
        _ => const FakeApiResponse(404, 'Introuvable'),
      };
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('groups the units by product and opens a unit from the expanded group', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer();

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);

    expect(find.text('3 exemplaires · valeur 41,00\u00a0€ pour 30,00\u00a0€ investis · 1 sans prix, non compté'), findsOneWidget);
    expect(find.text('Coffret Dracaufeu'), findsOneWidget);
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('2 lieux'), findsOneWidget);
    expect(find.text('Achat 30,00\u00a0€'), findsOneWidget);
    expect(find.text('41,00\u00a0€'), findsOneWidget);
    expect(find.text('+11,00\u00a0€'), findsOneWidget);
    expect(find.text('pas de prix'), findsOneWidget);
    expect(find.text('en livraison'), findsOneWidget);

    await tester.tap(find.text('Voir les 2 exemplaires'));
    await tester.pumpAndSettle();
    expect(find.text('Acheté le 20/11/2026'), findsOneWidget);
    expect(find.text('Masquer les exemplaires'), findsOneWidget);

    await tester.tap(find.text('Acheté le 20/11/2026'));
    await tester.pumpAndSettle();
    expect(find.text('page /stock/b'), findsOneWidget);
  });

  testWidgets('switches to one card per unit, remembers it and filters by category', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer();

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);
    await tester.tap(find.text('Par exemplaire'));
    await tester.pumpAndSettle();

    expect(find.text('Coffret Dracaufeu'), findsNWidgets(2));
    expect(await const FlutterSecureStorage().read(key: 'kairos:stock-list-mode'), 'by-unit');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Jouet'));
    await tester.pumpAndSettle();

    expect(stockServer.server.requestsTo('GET', '/api/stock-items').last.query, {'category': ['toy']});
    expect(find.text('Coffret Dracaufeu'), findsNothing);
    expect(find.text('Peluche Évoli'), findsOneWidget);

    await tester.tap(find.text('Peluche Évoli'));
    await tester.pumpAndSettle();
    expect(find.text('page /stock/c'), findsOneWidget);
  });

  testWidgets('sends the search and the status to the server', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer();

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);
    await tester.enterText(find.widgetWithText(TextField, 'Rechercher'), ' evoli ');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(stockServer.server.requestsTo('GET', '/api/stock-items').last.query, {'search': ['evoli']});

    await tester.tap(find.text('Statut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('vendu – en livraison').last);
    await tester.pumpAndSettle();
    expect(stockServer.server.requestsTo('GET', '/api/stock-items').last.query, {'status': ['sold-in-transit'], 'search': ['evoli']});
  });

  testWidgets('schedules the price refresh of the whole stock', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer();

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);
    await tester.tap(find.text('Relever tout mon stock'));
    await tester.pumpAndSettle();

    expect(find.text('2 produits programmés'), findsOneWidget);
  });

  testWidgets('reports a failed price refresh', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer(refreshAnswer: const FakeApiResponse(500, 'Erreur'));

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);
    await tester.tap(find.text('Relever tout mon stock'));
    await tester.pumpAndSettle();

    expect(find.text('Impossible de programmer le relevé des prix.'), findsOneWidget);
  });

  testWidgets('selects a group to sell it or move it to another place', (tester) async {
    useTallScreen(tester);
    final stockServer = StockServer();

    await pumpKairosScreen(tester, const StockListScreen(), server: stockServer.server);
    await tester.longPress(find.text('Peluche Évoli'));
    await tester.pumpAndSettle();

    expect(find.text('1 exemplaire sélectionné'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Vendre')).onPressed, isNull);

    await tester.tap(find.text('Peluche Évoli'));
    await tester.tap(find.text('Coffret Dracaufeu'));
    await tester.pumpAndSettle();
    expect(find.text('2 exemplaires sélectionnés'), findsOneWidget);

    await tester.tap(find.text('Changer de lieu'));
    await tester.pumpAndSettle();
    expect(find.text('Changer de lieu · 2 exemplaires'), findsOneWidget);
    expect(find.text('Laisser vide pour retirer le lieu.'), findsOneWidget);
    await tester.tap(find.text('Nouveau lieu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grenier').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Déplacer'));
    await tester.pumpAndSettle();

    expect(stockServer.server.requestsTo('PATCH', '/api/stock-items').single.body, {'stockItemIds': ['a', 'b'], 'locationId': 'location-2'});
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Terminer'), findsNothing);

    await tester.tap(find.text('Sélectionner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coffret Dracaufeu'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Vendre'));
    await tester.pumpAndSettle();
    expect(find.text('page /ventes/nouvelle?exemplaires=a,b'), findsOneWidget);
  });

  testWidgets('keeps the relocation dialog open on failure', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => switch ((request.method, request.path)) {
          ('PATCH', _) => const FakeApiResponse(404, 'Introuvable'),
          ('GET', '/api/stock-items') => [stockItemJson(id: 'a')],
          ('GET', '/api/stock/value') => stockValueJson(const []),
          _ => <Object>[],
        });

    await pumpKairosScreen(tester, const StockListScreen(), server: server);
    await tester.tap(find.text('Sélectionner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coffret Dracaufeu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Changer de lieu'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Déplacer'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('PATCH', '/api/stock-items').single.body, {'stockItemIds': ['a'], 'locationId': null});
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Introuvable'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Retour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionner'), findsOneWidget);
  });

  testWidgets('shows the empty stock', (tester) async {
    final server = FakeKairosServer((request) => request.path == '/api/stock/value' ? stockValueJson(const []) : <Object>[]);

    await pumpKairosScreen(tester, const StockListScreen(), server: server);

    expect(find.text('Aucun exemplaire en stock.'), findsOneWidget);
    expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Sélectionner')).onPressed, isNull);
  });
}
