import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';

void main() {
  test('describes incoming parcels and outgoing deliveries', () {
    final deliveries = Deliveries.fromJson(const {
      'incoming': [
        {
          'purchaseId': 'purchase-1',
          'sellerLabel': null,
          'purchasedOn': '2026-12-01',
          'trackingReference': null,
          'products': [
            {'productId': 'p1', 'productName': 'Coffret', 'unitCount': 2},
            {'productId': 'p2', 'productName': 'Display', 'unitCount': 1},
          ],
          'unitCount': 3,
        },
        {'purchaseId': 'purchase-2', 'sellerLabel': 'Lucie', 'purchasedOn': '2026-12-02', 'trackingReference': 'X', 'products': [], 'unitCount': 1},
      ],
      'outgoing': [
        {'saleId': 'sale-1', 'productNames': ['Coffret', 'Coffret'], 'trackingReference': null, 'soldOn': '2026-12-03'},
      ],
    });

    expect(deliveries.incoming.first.title, 'Colis');
    expect(deliveries.incoming.first.detail, 'Acheté le 2026-12-01 · 3 articles');
    expect(deliveries.incoming.first.products.map((product) => product.displayedText), ['Coffret ×2', 'Display']);
    expect(deliveries.incoming.last.title, 'Colis de Lucie');
    expect(deliveries.incoming.last.detail, 'Acheté le 2026-12-02 · 1 article');
    expect(deliveries.outgoing.single.title, 'Coffret, Coffret');
    expect(deliveries.outgoing.single.detail, 'Vendu le 2026-12-03');
  });

  test('validates a delivery date in the web order', () {
    String? problemOf(String chosenDate, DeliveryDateKind kind) =>
        validateDeliveryDate(chosenDate, today: '2026-12-18', earliestDate: '2026-12-10', kind: kind);

    expect(problemOf('', DeliveryDateKind.reception), 'Choisissez une date');
    expect(problemOf('2026-02-30', DeliveryDateKind.reception), 'Choisissez une date');
    expect(problemOf('2026-12-19', DeliveryDateKind.reception), 'La date ne peut pas être dans le futur');
    expect(problemOf('2026-12-09', DeliveryDateKind.reception), 'La réception ne peut pas précéder l’achat');
    expect(problemOf('2026-12-09', DeliveryDateKind.delivery), 'La livraison ne peut pas précéder la vente');
    expect(problemOf('2026-12-10', DeliveryDateKind.delivery), isNull);
    expect(DeliveryDateKind.reception.title, 'Date de réception');
    expect(DeliveryDateKind.delivery.confirmLabel, 'Livré');
  });

  test('recognises tracking links', () {
    expect(isTrackingUrl('HTTPS://suivi.example/123'), isTrue);
    expect(isTrackingUrl('http://x'), isTrue);
    expect(isTrackingUrl('6A123456789'), isFalse);
  });
}
