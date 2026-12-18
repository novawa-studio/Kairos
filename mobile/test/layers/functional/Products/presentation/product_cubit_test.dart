import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/data/products_repository.dart';
import 'package:kairos/layers/functional/Products/presentation/product_cubit.dart';

import '../../../../support/kairos_test_harness.dart';
import 'product_fixtures.dart';

void main() {
  test('chooses sealed new by default and keeps the selected column after a reload', () async {
    final server = FakeKairosServer(answerProductRequests);
    final cubit = ProductCubit(ProductsRepository(buildTestDependencies(server).api), productId: 'p-1');
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.loadStatus, ProductLoadStatus.loaded);
    expect(cubit.state.selectedColumnKey, 'sealed-new');
    expect(cubit.state.highlightedSnapshotId, 'snapshot-ebay');

    cubit.selectColumn('opened-complete');
    await cubit.load();
    expect(cubit.state.selectedColumnKey, 'opened-complete');
    expect(cubit.state.retainedValueDescription.isApproximate, isTrue);
  });

  test('runs one price action at a time', () async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '$productPath/refresh-prices') {
        return {'unavailableSources': const []};
      }
      return answerProductRequests(request);
    });
    final cubit = ProductCubit(ProductsRepository(buildTestDependencies(server).api), productId: 'p-1');
    addTearDown(cubit.close);
    await cubit.load();

    await Future.wait([cubit.refreshPrices(), cubit.refreshPrices()]);

    expect(server.requestsTo('POST', '$productPath/refresh-prices'), hasLength(1));
    expect(cubit.state.refreshMessage, 'Prix relevés.');
    expect(cubit.state.isBusy, isFalse);
  });
}
