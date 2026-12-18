import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/presentation/scan_screen.dart';

import '../../../../support/kairos_test_harness.dart';

void main() {
  testWidgets('redirects to the barcode tab of the add page', (tester) async {
    await pumpKairosScreen(tester, const ScanScreen(), server: FakeKairosServer((request) => null), initialLocation: '/ajouter/scan');

    expect(find.text('page /ajouter?onglet=code-barres'), findsOneWidget);
  });
}
