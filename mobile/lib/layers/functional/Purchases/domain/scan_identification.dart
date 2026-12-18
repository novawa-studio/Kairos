import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';

class BarcodeIdentification extends Equatable {
  const BarcodeIdentification({required this.barcode, required this.knownProduct, required this.candidates, required this.unavailableSources});

  factory BarcodeIdentification.fromJson(Map<String, dynamic> json) {
    final knownProductJson = json['knownProduct'] as Map<String, dynamic>?;
    return BarcodeIdentification(
      barcode: json['barcode'] as String? ?? '',
      knownProduct: knownProductJson == null ? null : ProductReference.fromProductJson(knownProductJson),
      candidates: readProductCandidates(json['candidates']),
      unavailableSources: readStringList(json['unavailableSources']),
    );
  }

  final String barcode;
  final ProductReference? knownProduct;
  final List<ProductCandidate> candidates;
  final List<String> unavailableSources;

  @override
  List<Object?> get props => [barcode, knownProduct, candidates, unavailableSources];
}

const Map<String, String> _identificationSourceLabels = {'openbeautyfacts': 'Open Beauty Facts', 'upcitemdb': 'UPCitemdb'};

String? describeUnavailableIdentificationSources(List<String> sourceNames) => sourceNames.isEmpty
    ? null
    : 'Sources indisponibles : ${sourceNames.map((sourceName) => _identificationSourceLabels[sourceName] ?? sourceName).join(', ')}';

class PhotoIdentification extends Equatable {
  const PhotoIdentification({
    required this.autoPicked,
    required this.candidates,
    required this.uploadFingerprint,
    required this.degradedReasons,
    required this.unavailableSources,
  });

  factory PhotoIdentification.fromJson(Map<String, dynamic> json) {
    final autoPickedJson = json['autoPicked'] as Map<String, dynamic>?;
    return PhotoIdentification(
      autoPicked: autoPickedJson == null ? null : ProductCandidate.fromJson(autoPickedJson),
      candidates: readProductCandidates(json['candidates']),
      uploadFingerprint: json['uploadFingerprint'] as String?,
      degradedReasons: readStringList(json['degradedReasons']),
      unavailableSources: readStringList(json['unavailableSources']),
    );
  }

  final ProductCandidate? autoPicked;
  final List<ProductCandidate> candidates;
  final String? uploadFingerprint;
  final List<String> degradedReasons;
  final List<String> unavailableSources;

  ProductReference? get autoPickedProduct => autoPicked?.catalogueReference;

  @override
  List<Object?> get props => [autoPicked, candidates, uploadFingerprint, degradedReasons, unavailableSources];
}

const Map<String, String> _degradedReasonMessages = {
  'image-embedder-unavailable': 'La reconnaissance visuelle est indisponible pour le moment.',
  'text-reader-unavailable': 'La lecture du texte est indisponible pour le moment.',
};

List<String> describeDegradedReasons(List<String> degradedReasons) => [
      for (final degradedReason in degradedReasons) ?_degradedReasonMessages[degradedReason],
    ];

String? describeUnavailablePhotoSources(List<String> sourceNames) =>
    sourceNames.isEmpty ? null : 'Sources indisponibles : ${sourceNames.join(', ')}';

enum PhotoUploadFormat {
  jpeg('photo.jpg', 'image/jpeg'),
  png('photo.png', 'image/png');

  const PhotoUploadFormat(this.fileName, this.contentType);

  final String fileName;
  final String contentType;
}

const List<int> _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

PhotoUploadFormat detectPhotoUploadFormat(List<int> photoBytes) {
  if (photoBytes.length < _pngSignature.length) {
    return PhotoUploadFormat.jpeg;
  }
  for (final (position, signatureByte) in _pngSignature.indexed) {
    if (photoBytes[position] != signatureByte) {
      return PhotoUploadFormat.jpeg;
    }
  }
  return PhotoUploadFormat.png;
}

const int photoLongestSideInPixels = 1024;
const int photoJpegQuality = 85;
