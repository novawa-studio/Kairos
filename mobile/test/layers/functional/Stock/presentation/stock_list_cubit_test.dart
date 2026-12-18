import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Stock/data/stock_list_mode_store.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_list_cubit.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:mocktail/mocktail.dart';

import '../support/stock_item_json.dart';

class MockStockRepository extends Mock implements StockRepository {}

class MockLocationsRepository extends Mock implements LocationsRepository {}

class MockStockListModeStore extends Mock implements StockListModeStore {}

StockItem stockItemWithId(String id, {String productCategory = 'pokemon-sealed'}) =>
    StockItem.fromJson(stockItemJson(id: id, productId: 'product-$id', productCategory: productCategory));

void main() {
  late MockStockRepository stockRepository;
  late MockLocationsRepository locationsRepository;
  late MockStockListModeStore listModeStore;

  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    registerFallbackValue(const StockListFilters());
    registerFallbackValue(StockListMode.byProduct);
  });

  setUp(() {
    stockRepository = MockStockRepository();
    locationsRepository = MockLocationsRepository();
    listModeStore = MockStockListModeStore();
    when(() => locationsRepository.list()).thenAnswer((_) async => const []);
    when(() => listModeStore.read()).thenAnswer((_) async => StockListMode.byUnit);
    when(() => listModeStore.write(any())).thenAnswer((_) async {});
    when(() => stockRepository.fetchStockValue()).thenThrow(const KairosApiFailure(statusCode: 500, message: 'Erreur'));
  });

  StockListCubit buildCubit() => StockListCubit(
        stockRepository: stockRepository,
        locationsRepository: locationsRepository,
        listModeStore: listModeStore,
        searchDebounce: Duration.zero,
      );

  blocTest<StockListCubit, StockListState>(
    'reads the remembered list mode and tolerates a missing valuation',
    setUp: () => when(() => stockRepository.listStockItems(any())).thenAnswer((_) async => [stockItemWithId('a')]),
    build: buildCubit,
    act: (cubit) => cubit.start(),
    verify: (cubit) {
      expect(cubit.state.listMode, StockListMode.byUnit);
      expect(cubit.state.valuationsByStockItemId, isEmpty);
      expect(cubit.state.sortedRows.single.valueDescription.state, StockItemValueState.noPrice);
    },
  );

  blocTest<StockListCubit, StockListState>(
    'drops the selected units that the new filter hides',
    setUp: () => when(() => stockRepository.listStockItems(any())).thenAnswer((invocation) async {
      final filters = invocation.positionalArguments.single as StockListFilters;
      return filters.category == ProductCategory.toy
          ? [stockItemWithId('toy-1', productCategory: 'toy')]
          : [stockItemWithId('a'), stockItemWithId('toy-1', productCategory: 'toy')];
    }),
    build: buildCubit,
    act: (cubit) async {
      await cubit.start();
      cubit
        ..toggleStockItem('a')
        ..toggleStockItem('toy-1');
      await cubit.changeCategory(ProductCategory.toy);
    },
    verify: (cubit) {
      expect(cubit.state.isSelecting, isTrue);
      expect(cubit.state.selectedStockItemIds, ['toy-1']);
    },
  );

  blocTest<StockListCubit, StockListState>(
    'ignores a stock answer that arrives after a newer one',
    setUp: () {
      final slowAnswer = Completer<List<StockItem>>();
      var requestCount = 0;
      when(() => stockRepository.listStockItems(any())).thenAnswer((_) {
        requestCount += 1;
        return requestCount == 1 ? slowAnswer.future : Future.value([stockItemWithId('fresh')]);
      });
      addTearDown(() => slowAnswer.complete([stockItemWithId('stale')]));
    },
    build: buildCubit,
    act: (cubit) async {
      unawaited(cubit.loadStockItems());
      await cubit.changeStatus(StockItemStatus.sold);
    },
    verify: (cubit) => expect(cubit.state.stockItems.single.id, 'fresh'),
  );

  blocTest<StockListCubit, StockListState>(
    'remembers the chosen list mode',
    setUp: () => when(() => stockRepository.listStockItems(any())).thenAnswer((_) async => const []),
    build: buildCubit,
    act: (cubit) => cubit.changeListMode(StockListMode.byUnit),
    verify: (cubit) => verify(() => listModeStore.write(StockListMode.byUnit)).called(1),
  );
}
