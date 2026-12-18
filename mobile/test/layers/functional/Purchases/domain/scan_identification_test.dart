import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/domain/scan_identification.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

void main() {
  test('reads a barcode identification', () {
    final identification = BarcodeIdentification.fromJson({
      'barcode': '3760123456784',
      'knownProduct': {'id': 'p-1', 'name': 'ETB', 'category': 'pokemon-sealed'},
      'candidates': const [],
      'unavailableSources': ['upcitemdb'],
    });
    expect(identification.knownProduct?.category, ProductCategory.pokemonSealed);
    expect(describeUnavailableIdentificationSources(identification.unavailableSources), 'Sources indisponibles : UPCitemdb');
    expect(describeUnavailableIdentificationSources(const []), isNull);
  });

  test('reads a photo identification and its auto-picked product', () {
    final identification = PhotoIdentification.fromJson({
      'autoPicked': {
        'origin': 'catalogue',
        'label': 'ETB',
        'productId': 'p-1',
        'draft': {'name': 'ETB', 'category': 'pokemon-sealed'},
      },
      'candidates': const [],
      'uploadFingerprint': 'fingerprint',
      'degradedReasons': ['text-reader-unavailable', 'unknown-reason'],
      'unavailableSources': const [],
    });
    expect(identification.autoPickedProduct?.id, 'p-1');
    expect(describeDegradedReasons(identification.degradedReasons), ['La lecture du texte est indisponible pour le moment.']);
    expect(describeUnavailablePhotoSources(const ['cardmarket']), 'Sources indisponibles : cardmarket');
  });

  test('detects PNG photos and defaults to JPEG', () {
    expect(detectPhotoUploadFormat(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0]), PhotoUploadFormat.png);
    expect(detectPhotoUploadFormat(const [0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0]), PhotoUploadFormat.jpeg);
    expect(PhotoUploadFormat.jpeg.contentType, 'image/jpeg');
  });
}
