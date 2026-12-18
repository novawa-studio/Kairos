import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Dashboard/presentation/dashboard_screen.dart';

import '../../../../support/kairos_test_harness.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Map<String, Object?> dashboardJson({List<Map<String, Object?>> valueHistory = const [], List<Map<String, Object?>> recentSales = const []}) => {
      'stockValue': {
        'purchaseCostCents': 15000,
        'valuedPurchaseCostCents': 10000,
        'estimatedValueCents': 11234,
        'latentGainCents': 1234,
        'valuedItemCount': 2,
        'approximateItemCount': 1,
        'unvaluedItemCount': 2,
      },
      'valueHistory': valueHistory,
      'recentSales': recentSales,
      'deliveriesInProgress': {'incoming': 2, 'outgoing': 1},
      'debtTotals': {'owedToMeCents': 5000, 'iOweCents': 7000},
    };

Map<String, Object?> snapshotJson(String snapshotOn) => {
      'ownerId': 'member-id',
      'snapshotOn': snapshotOn,
      'purchaseCostCents': 10000,
      'valuedPurchaseCostCents': 10000,
      'estimatedValueCents': 12000,
      'valuedItemCount': 2,
      'approximateItemCount': 0,
      'unvaluedItemCount': 0,
    };

void main() {
  testWidgets('shows the stock value, the activity and the recent sales', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => dashboardJson(
          valueHistory: [snapshotJson('2026-12-17'), snapshotJson('2026-12-16')],
          recentSales: [
            {
              'id': 'sale-1',
              'soldOn': '2026-12-10',
              'platform': 'Vinted',
              'totalPriceCents': 4500,
              'trackingReference': null,
              'deliveredOn': null,
              'saleNetCents': 4500,
              'netProfitCents': -250,
              'items': <Object>[],
            },
          ],
        ));

    await pumpKairosScreen(tester, const DashboardScreen(), server: server);

    expect(find.text('Valeur actuelle'), findsOneWidget);
    expect(find.text('112,34\u00a0€'), findsOneWidget);
    expect(find.text('+12,3\u00a0%'), findsOneWidget);
    expect(find.text('150,00\u00a0€'), findsOneWidget);
    expect(find.text('4 exemplaires'), findsOneWidget);
    expect(find.text('+12,34\u00a0€'), findsOneWidget);
    expect(find.text('≈ 1 estimé d’après un état voisin'), findsOneWidget);
    expect(find.text('2 sans prix, non comptés'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    expect(find.text('Dernier relevé quotidien : 17/12/2026'), findsOneWidget);
    expect(find.text('2 · 1'), findsOneWidget);
    expect(find.text('-20,00\u00a0€'), findsOneWidget);
    expect(find.text('On me doit 50,00\u00a0€ · Je dois 70,00\u00a0€'), findsOneWidget);
    expect(find.text('Vinted'), findsOneWidget);
    expect(find.text('10/12/2026'), findsOneWidget);
    expect(find.text('-2,50\u00a0€'), findsOneWidget);

    await tester.tap(find.text('Livraisons en cours'));
    await tester.pumpAndSettle();
    expect(find.text('page /livraisons'), findsOneWidget);
  });

  testWidgets('explains the missing history and sales', (tester) async {
    useTallScreen(tester);
    final server = FakeKairosServer((request) => dashboardJson());

    await pumpKairosScreen(tester, const DashboardScreen(), server: server);

    expect(find.text('Pas encore d’historique : le premier relevé quotidien arrive à 6 h.'), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
    expect(find.text('Aucune vente.'), findsOneWidget);

    await tester.tap(find.text('Dettes ouvertes'));
    await tester.pumpAndSettle();
    expect(find.text('page /dettes'), findsOneWidget);
  });

  testWidgets('shows the loading failure', (tester) async {
    final server = FakeKairosServer((request) => const FakeApiResponse(500, 'Erreur'));

    await pumpKairosScreen(tester, const DashboardScreen(), server: server);

    expect(find.text('Impossible de charger le tableau de bord.'), findsOneWidget);
  });
}
