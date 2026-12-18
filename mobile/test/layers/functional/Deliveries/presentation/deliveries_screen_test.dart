import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/deliveries_screen.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';

import '../../../../support/kairos_test_harness.dart';

Map<String, Object?> deliveriesJson() => {
      'incoming': [
        {
          'purchaseId': 'purchase-1',
          'sellerLabel': 'Lucie',
          'purchasedOn': '2026-12-01',
          'trackingReference': '6A123',
          'products': [
            {'productId': 'p1', 'productName': 'Coffret', 'unitCount': 2},
          ],
          'unitCount': 2,
        },
      ],
      'outgoing': [
        {'saleId': 'sale-1', 'productNames': ['Display'], 'trackingReference': 'https://suivi.example/1', 'soldOn': '2026-12-03'},
      ],
    };

void main() {
  testWidgets('lists the parcels and receives one today', (tester) async {
    final server = FakeKairosServer((request) => request.method == 'POST' ? <String, Object?>{} : deliveriesJson());

    await pumpKairosScreen(tester, const DeliveriesScreen(), server: server);

    expect(find.text('Colis de Lucie'), findsOneWidget);
    expect(find.text('Acheté le 2026-12-01 · 2 articles'), findsOneWidget);
    expect(find.text('• Coffret ×2'), findsOneWidget);
    expect(find.text('Display'), findsOneWidget);
    expect(find.text('Vendu le 2026-12-03'), findsOneWidget);
    expect(find.text('https://suivi.example/1'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Reçu'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/purchases/purchase-1/receive').single.body, {'receivedOn': todayAsCalendarDate()});
    expect(server.requestsTo('GET', '/api/deliveries').length, 2);
  });

  testWidgets('shows the empty sections', (tester) async {
    final server = FakeKairosServer((request) => {'incoming': <Object>[], 'outgoing': <Object>[]});

    await pumpKairosScreen(tester, const DeliveriesScreen(), server: server);

    expect(find.text('Aucun colis en attente de réception.'), findsOneWidget);
    expect(find.text('Aucun colis en cours de livraison.'), findsOneWidget);
  });

  testWidgets('shows the refusal of a delivery at the top of the page', (tester) async {
    final server = FakeKairosServer((request) =>
        request.method == 'POST' ? const FakeApiResponse(422, 'La livraison ne peut pas précéder la vente') : deliveriesJson());

    await pumpKairosScreen(tester, const DeliveriesScreen(), server: server);
    await tester.tap(find.widgetWithText(FilledButton, 'Livré'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/sales/sale-1/delivered').single.body, {'deliveredOn': todayAsCalendarDate()});
    expect(find.text('La livraison ne peut pas précéder la vente'), findsOneWidget);
  });

  testWidgets('confirms another date in the dialog and keeps it open on failure', (tester) async {
    var shouldFail = true;
    final server = FakeKairosServer((request) {
      if (request.method == 'POST') {
        return shouldFail ? const FakeApiResponse(409, 'Rien à recevoir') : <String, Object?>{};
      }
      return deliveriesJson();
    });

    await pumpKairosScreen(tester, const DeliveriesScreen(), server: server);
    await tester.tap(find.widgetWithText(TextButton, 'Autre date').first);
    await tester.pumpAndSettle();

    expect(find.text('Date de réception'), findsOneWidget);
    expect(find.text(formatCalendarDate(todayAsCalendarDate())), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Reçu')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Rien à recevoir'), findsNWidgets(2));

    shouldFail = false;
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(FilledButton, 'Reçu')));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(server.requestsTo('POST', '/api/purchases/purchase-1/receive').length, 2);
    expect(find.text('Rien à recevoir'), findsNothing);
  });

  testWidgets('copies a plain tracking reference', (tester) async {
    final copiedTexts = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
      if (methodCall.method == 'Clipboard.setData') {
        copiedTexts.add((methodCall.arguments as Map)['text'] as String);
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final server = FakeKairosServer((request) => deliveriesJson());

    await pumpKairosScreen(tester, const DeliveriesScreen(), server: server);
    await tester.tap(find.byTooltip('Copier la référence de suivi'));
    await tester.pumpAndSettle();

    expect(copiedTexts, ['6A123']);
    expect(find.text('Copiée'), findsOneWidget);
  });
}
