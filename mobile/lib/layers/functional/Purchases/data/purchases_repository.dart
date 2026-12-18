import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class PurchasesRepository {
  const PurchasesRepository(this._api);

  final KairosApi _api;

  Future<bool> isPhotoRecognitionAvailable() async {
    try {
      final featuresJson = await _api.getJson('/api/settings/features') as Map<String, dynamic>?;
      return featuresJson?['photoRecognition'] != false;
    } on KairosApiFailure {
      return true;
    }
  }

  Future<List<String>> listGradingCompanies() async =>
      [...(await _api.getJson('/api/stock-items/grading-companies') as List<dynamic>? ?? const []).cast<String>()];

  Future<List<int>> previewAllocation(Map<String, Object?> previewBody) async {
    final previewJson = await _api.postJson('/api/purchases/allocation-preview', previewBody) as Map<String, dynamic>;
    return [for (final allocatedCents in previewJson['allocatedPurchaseCents'] as List<dynamic>) (allocatedCents as num).toInt()];
  }

  Future<String> createPurchase(Map<String, Object?> purchaseBody) async {
    final createdJson = await _api.postJson('/api/purchases', purchaseBody) as Map<String, dynamic>;
    return (createdJson['purchase'] as Map<String, dynamic>)['id'] as String;
  }

  Future<void> createDebt(Map<String, Object?> debtBody) => _api.postJson('/api/debts', debtBody);
}
