import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';

class PlatformFeeRatesRepository {
  const PlatformFeeRatesRepository(this._api);

  static const String _endpoint = '/api/platform-fee-rates';

  final KairosApi _api;

  Future<List<PlatformFeeRate>> list() async => (await _api.getJson(_endpoint) as List<dynamic>)
      .map((rateJson) => PlatformFeeRate.fromJson(rateJson as Map<String, dynamic>))
      .toList();

  Future<void> create(PlatformFeeRateDraft draft) => _api.postJson(_endpoint, draft.toJson());

  Future<void> update(String rateId, PlatformFeeRateDraft draft) => _api.patchJson('$_endpoint/${Uri.encodeComponent(rateId)}', draft.toJson());

  Future<void> delete(String rateId) => _api.delete('$_endpoint/${Uri.encodeComponent(rateId)}');
}
