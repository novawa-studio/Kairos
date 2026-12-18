import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Sales/data/sales_repository.dart';
import 'package:kairos/layers/functional/Sales/presentation/new_sale_cubit.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:mocktail/mocktail.dart';

import '../../Stock/support/stock_item_json.dart';

class MockSalesRepository extends Mock implements SalesRepository {}

class MockStockRepository extends Mock implements StockRepository {}

class MockPersonsRepository extends Mock implements PersonsRepository {}

void main() {
  late MockSalesRepository salesRepository;
  late MockStockRepository stockRepository;
  late MockPersonsRepository personsRepository;

  setUpAll(() => registerFallbackValue(const StockListFilters()));

  setUp(() {
    salesRepository = MockSalesRepository();
    stockRepository = MockStockRepository();
    personsRepository = MockPersonsRepository();
    when(() => stockRepository.listStockItems(any())).thenAnswer((_) async => [
          StockItem.fromJson(stockItemJson(id: 'a', productId: 'p1', allocatedPurchaseCents: 1000, purchasedOn: '2026-10-01')),
          StockItem.fromJson(stockItemJson(id: 'b', productId: 'p1', allocatedPurchaseCents: 1500, purchasedOn: '2026-11-01')),
        ]);
    when(() => personsRepository.list()).thenAnswer((_) async => const []);
    when(() => salesRepository.listPlatformFeeRates())
        .thenAnswer((_) async => const [PlatformFeeRate(id: 'rate-1', platform: 'eBay', feeBasisPoints: 1000, fixedFeeCents: 30)]);
    when(() => salesRepository.fetchLatestPackagingCostCents()).thenAnswer((_) async => null);
  });

  NewSaleCubit buildCubit({String? requestedStockItemIds}) => NewSaleCubit(
        salesRepository: salesRepository,
        stockRepository: stockRepository,
        personsRepository: personsRepository,
        soldOn: '2026-12-18',
        requestedStockItemIds: requestedStockItemIds,
      );

  blocTest<NewSaleCubit, NewSaleState>(
    'keeps the preselection until the user changes the selection',
    build: () => buildCubit(requestedStockItemIds: 'b,unknown'),
    act: (cubit) async {
      await cubit.start();
      expect(cubit.state.selectedStockItemIds, ['b']);
      cubit.addUnitOfGroup('p1|sealed-new');
      expect(cubit.state.selectedStockItemIds, ['b', 'a']);
      cubit.removeUnitOfGroup('p1|sealed-new');
    },
    verify: (cubit) {
      expect(cubit.state.chosenStockItemIds, ['b']);
      expect(cubit.state.purchaseCostCents, 1500);
      verify(() => stockRepository.listStockItems(const StockListFilters(status: StockItemStatus.inStock))).called(1);
    },
  );

  blocTest<NewSaleCubit, NewSaleState>(
    'follows the suggested fees until the user types them',
    build: buildCubit,
    act: (cubit) async {
      await cubit.start();
      cubit
        ..changePlatform('ebay')
        ..changeTotalPrice('20');
      expect(cubit.state.platformFeesText, '2,30');
      cubit
        ..changePlatformFees('')
        ..changeTotalPrice('40');
    },
    verify: (cubit) {
      expect(cubit.state.platformFeesText, '');
      expect(cubit.state.packagingCostText, '');
      expect(cubit.state.saleNetCents, 4000);
    },
  );

  blocTest<NewSaleCubit, NewSaleState>(
    'records the sale once and retries only the debt',
    setUp: () {
      when(() => salesRepository.createSale(any())).thenAnswer((_) async => 'sale-1');
      when(() => salesRepository.createDebt(any())).thenThrow(const KairosApiFailure(statusCode: 404, message: 'Introuvable'));
    },
    build: () => buildCubit(requestedStockItemIds: 'a'),
    act: (cubit) async {
      await cubit.start();
      cubit
        ..changePlatform('Vinted')
        ..changeTotalPrice('12')
        ..changeNotYetPaid(true)
        ..changeBuyer('person-1');
      expect(await cubit.submit(), isFalse);
      expect(cubit.state.isLocked, isTrue);
      cubit.addUnitOfGroup('p1|sealed-new');
      expect(await cubit.submit(), isFalse);
    },
    verify: (cubit) {
      verify(() => salesRepository.createSale(any())).called(1);
      verify(() => salesRepository.createDebt(any())).called(2);
      expect(cubit.state.selectedStockItemIds, ['a']);
      expect(cubit.state.createdTotalPriceCents, 1200);
      expect(cubit.state.errorMessage, 'La vente est enregistrée, mais la dette n’a pas pu être créée : Introuvable Réessayez pour la créer.');
    },
  );
}
