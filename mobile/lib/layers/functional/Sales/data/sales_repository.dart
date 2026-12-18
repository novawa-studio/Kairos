import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class SalesRepository {
  const SalesRepository(this._api);

  final KairosApi _api;

  Future<List<SaleSummary>> listSales() async =>
      [for (final saleJson in await _api.getJson('/api/sales') as List<dynamic>) SaleSummary.fromJson(saleJson as Map<String, dynamic>)];

  Future<void> cancelSale(String saleId) => _api.delete('/api/sales/$saleId');

  Future<String> createSale(Map<String, Object?> saleBody) async {
    final createdSale = await _api.postJson('/api/sales', saleBody) as Map<String, dynamic>;
    return (createdSale['sale'] as Map<String, dynamic>)['id'] as String;
  }

  Future<void> createDebt(Map<String, Object?> debtBody) => _api.postJson('/api/debts', debtBody);

  Future<int?> fetchLatestPackagingCostCents() async =>
      ((await _api.getJson('/api/sales/latest-packaging-cost') as Map<String, dynamic>)['packagingCostCents'] as num?)?.toInt();

  Future<List<PlatformFeeRate>> listPlatformFeeRates() async => [
        for (final rateJson in await _api.getJson('/api/platform-fee-rates') as List<dynamic>)
          PlatformFeeRate.fromJson(rateJson as Map<String, dynamic>),
      ];
}
