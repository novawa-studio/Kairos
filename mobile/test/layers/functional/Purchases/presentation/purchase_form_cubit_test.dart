import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/data/purchases_repository.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

import '../../../../support/kairos_test_harness.dart';

const ProductReference etbProduct = ProductReference(id: 'p-etb', name: 'ETB', category: ProductCategory.pokemonSealed);

PurchaseFormCubit buildPurchaseFormCubit(FakeKairosServer server) {
  final api = buildTestDependencies(server).api;
  return PurchaseFormCubit(
    purchasesRepository: PurchasesRepository(api),
    locationsRepository: LocationsRepository(api),
    personsRepository: PersonsRepository(api),
    today: '2026-12-18',
  );
}

void main() {
  test('keeps the recorded purchase and only retries the advance debt', () async {
    var isDebtServiceDown = true;
    final server = FakeKairosServer((request) => switch ((request.method, request.path)) {
          ('POST', '/api/purchases') => {
              'purchase': {'id': 'purchase-1'},
            },
          ('POST', '/api/debts') => isDebtServiceDown ? const FakeApiResponse(500, 'Service des dettes indisponible.') : {'id': 'debt-1'},
          _ => const FakeApiResponse(404, 'Introuvable'),
        });
    final cubit = buildPurchaseFormCubit(server);
    addTearDown(cubit.close);
    cubit
      ..addLine(etbProduct)
      ..changeTotalPriceText('50')
      ..changeAdvancedByPerson('person-1')
      ..changeAdvancedAmountText('20');

    expect(await cubit.submit(), isNull);
    expect(cubit.state.isLocked, isTrue);
    expect(
      cubit.state.errorMessage,
      'L’achat est enregistré, mais la dette n’a pas pu être créée : Service des dettes indisponible. Réessayez pour la créer.',
    );
    cubit.changeTotalPriceText('60');
    expect(cubit.state.draft.totalPriceText, '50');

    isDebtServiceDown = false;
    expect(await cubit.submit(), ['p-etb']);
    expect(server.requestsTo('POST', '/api/purchases'), hasLength(1));
    expect(server.requestsTo('POST', '/api/debts'), hasLength(2));
    expect(server.requestsTo('POST', '/api/debts').last.body, {
      'personId': 'person-1',
      'amountCents': 2000,
      'direction': 'i-owe',
      'reason': 'Achat avancé',
      'purchaseId': 'purchase-1',
      'createdOn': '2026-12-18',
    });
    expect(cubit.state.isPurchaseConfirmed, isTrue);
    expect(cubit.state.isLocked, isFalse);
    expect(cubit.state.draft.lines, isEmpty);
    expect(cubit.state.recordedPurchaseCount, 1);
  });

  test('shows the server message when the purchase is refused', () async {
    final server = FakeKairosServer((request) => const FakeApiResponse(422, 'Lieu inconnu.'));
    final cubit = buildPurchaseFormCubit(server);
    addTearDown(cubit.close);
    cubit
      ..addLine(etbProduct)
      ..changeTotalPriceText('50');

    expect(await cubit.submit(), isNull);
    expect(cubit.state.errorMessage, 'Lieu inconnu.');
    expect(cubit.state.isLocked, isFalse);
    expect(cubit.state.draft.lines, hasLength(1));
  });
}
