import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class DeliveriesRepository {
  const DeliveriesRepository(this._api);

  final KairosApi _api;

  Future<Deliveries> fetchDeliveries() async => Deliveries.fromJson(await _api.getJson('/api/deliveries') as Map<String, dynamic>);

  Future<void> receivePurchase(String purchaseId, String receivedOn) =>
      _api.postJson('/api/purchases/$purchaseId/receive', {'receivedOn': receivedOn});

  Future<void> markSaleDelivered(String saleId, String deliveredOn) =>
      _api.postJson('/api/sales/$saleId/delivered', {'deliveredOn': deliveredOn});
}
