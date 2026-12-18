import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';

void main() {
  test('lists the three modes when photo recognition is available', () {
    expect(buildAddModeTabs(cameraScanAvailable: true, photoRecognitionAvailable: true), [
      AddProductTab.barcode,
      AddProductTab.photo,
      AddProductTab.text,
    ]);
    expect(buildAddModeTabs(cameraScanAvailable: true, photoRecognitionAvailable: false), [AddProductTab.barcode, AddProductTab.text]);
    expect(buildAddModeTabs(cameraScanAvailable: false, photoRecognitionAvailable: true), [AddProductTab.text]);
  });

  test('resolves the displayed tab from the requested one', () {
    const availableTabs = [AddProductTab.barcode, AddProductTab.text];
    expect(resolveDisplayedAddTab(null, availableTabs), AddProductTab.barcode);
    expect(resolveDisplayedAddTab(AddProductTab.text, availableTabs), AddProductTab.text);
    expect(resolveDisplayedAddTab(AddProductTab.photo, availableTabs), AddProductTab.text);
  });

  test('reads the query value of a tab', () {
    expect(AddProductTab.fromQueryValue('code-barres'), AddProductTab.barcode);
    expect(AddProductTab.fromQueryValue('photo'), AddProductTab.photo);
    expect(AddProductTab.fromQueryValue('inconnu'), isNull);
  });

  test('offers the photo or the text search when the camera fails', () {
    expect(describeCameraFallback(photoRecognitionAvailable: true).linkLabel, 'ou prenez une photo');
    expect(describeCameraFallback(photoRecognitionAvailable: true).tab, AddProductTab.photo);
    expect(describeCameraFallback(photoRecognitionAvailable: false).linkLabel, 'ou cherchez le produit par son nom');
    expect(describeCameraFallback(photoRecognitionAvailable: false).tab, AddProductTab.text);
  });
}
