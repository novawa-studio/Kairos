import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_preselection.dart';

void main() {
  test('builds the sale creation path with encoded ids', () {
    expect(buildSaleCreationPath(['a', 'b c']), '/ventes/nouvelle?exemplaires=a,b%20c');
  });

  test('reads the preselected ids that are still in stock', () {
    expect(readPreselectedStockItemIds(' b ,a,b,zz', ['a', 'b', 'c']), ['b', 'a']);
    expect(readPreselectedStockItemIds(null, ['a']), isEmpty);
  });
}
