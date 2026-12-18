enum AddProductTab {
  barcode('code-barres', 'Code-barres'),
  photo('photo', 'Photo'),
  text('texte', 'Texte');

  const AddProductTab(this.queryValue, this.label);

  final String queryValue;
  final String label;

  static AddProductTab? fromQueryValue(String? queryValue) {
    for (final tab in values) {
      if (tab.queryValue == queryValue) return tab;
    }
    return null;
  }
}

List<AddProductTab> buildAddModeTabs({required bool cameraScanAvailable, required bool photoRecognitionAvailable}) {
  if (!cameraScanAvailable) {
    return const [AddProductTab.text];
  }
  return photoRecognitionAvailable
      ? const [AddProductTab.barcode, AddProductTab.photo, AddProductTab.text]
      : const [AddProductTab.barcode, AddProductTab.text];
}

AddProductTab resolveDisplayedAddTab(AddProductTab? requestedTab, List<AddProductTab> availableTabs) {
  if (requestedTab == null) {
    return availableTabs.isEmpty ? AddProductTab.text : availableTabs.first;
  }
  return availableTabs.contains(requestedTab) ? requestedTab : AddProductTab.text;
}

class CameraFallback {
  const CameraFallback({required this.tab, required this.linkLabel});

  final AddProductTab tab;
  final String linkLabel;
}

CameraFallback describeCameraFallback({required bool photoRecognitionAvailable}) => photoRecognitionAvailable
    ? const CameraFallback(tab: AddProductTab.photo, linkLabel: 'ou prenez une photo')
    : const CameraFallback(tab: AddProductTab.text, linkLabel: 'ou cherchez le produit par son nom');
