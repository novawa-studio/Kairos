import 'package:kairos/layers/functional/Purchases/domain/scan_identification.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';

class ScanRepository {
  const ScanRepository(this._api);

  final KairosApi _api;

  String _barcodePath(String barcode) => '/api/scan/barcode/${Uri.encodeComponent(barcode)}';

  Future<BarcodeIdentification> identifyBarcode(String barcode) async =>
      BarcodeIdentification.fromJson(await _api.getJson(_barcodePath(barcode)) as Map<String, dynamic>);

  Future<void> linkBarcode(String barcode, String productId) => _api.postJson('${_barcodePath(barcode)}/link', {'productId': productId});

  Future<PhotoIdentification> identifyPhoto(List<int> photoBytes) async {
    final uploadFormat = detectPhotoUploadFormat(photoBytes);
    final identificationJson = await _api.postMultipart(
      '/api/scan/photo',
      fileField: 'photo',
      fileBytes: photoBytes,
      fileName: uploadFormat.fileName,
      contentType: uploadFormat.contentType,
    );
    return PhotoIdentification.fromJson(identificationJson as Map<String, dynamic>);
  }

  Future<void> confirmPhoto({required String uploadFingerprint, required String productId}) async {
    try {
      await _api.postJson('/api/scan/photo/confirm', {'uploadFingerprint': uploadFingerprint, 'productId': productId});
    } on KairosApiFailure {
      return;
    }
  }
}
