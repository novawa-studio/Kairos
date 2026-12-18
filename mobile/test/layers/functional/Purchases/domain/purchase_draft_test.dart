import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/domain/purchase_draft.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

const ProductReference etbProduct = ProductReference(id: 'p-etb', name: 'ETB Évolutions', category: ProductCategory.pokemonSealed);
const ProductReference boosterProduct = ProductReference(id: 'p-booster', name: 'Booster', category: ProductCategory.pokemonSealed);
const ProductReference gradedProduct = ProductReference(id: 'p-graded', name: 'Dracaufeu PSA', category: ProductCategory.gradedCard);

PurchaseDraft draftWith(List<ProductReference> products) {
  var draft = const PurchaseDraft(purchasedOn: '2026-12-18');
  for (final (position, product) in products.indexed) {
    draft = draft.withProductAdded(product, newLineKey: position + 1);
  }
  return draft;
}

void main() {
  group('withProductAdded', () {
    test('adds one more unit to the latest line of the same product', () {
      final draft = draftWith([etbProduct, boosterProduct, etbProduct]);
      expect(draft.lines, hasLength(2));
      expect(draft.lines.first.quantity, 2);
      expect(draft.unitCount, 3);
    });

    test('starts a new line for every graded card', () {
      final draft = draftWith([gradedProduct, gradedProduct]);
      expect(draft.lines, hasLength(2));
      expect(draft.lines.first.condition, ConditionCode.graded);
    });

    test('starts with the first condition of the category', () {
      expect(draftWith([etbProduct]).lines.single.condition, ConditionCode.sealedNew);
    });
  });

  group('quantities', () {
    test('increments and decrements a line, removing it at zero', () {
      final draft = draftWith([etbProduct]).withOneUnitMore(1);
      expect(draft.lines.single.quantity, 2);
      expect(draft.withOneUnitLess(1).lines.single.quantity, 1);
      expect(draft.withOneUnitLess(1).withOneUnitLess(1).lines, isEmpty);
    });

    test('never increments a graded line', () {
      expect(draftWith([gradedProduct]).withOneUnitMore(1).lines.single.quantity, 1);
    });

    test('removes the latest unit of a product', () {
      final draft = draftWith([etbProduct, etbProduct, boosterProduct]);
      final withdrawnDraft = draft.withLatestUnitOfProductRemoved('p-etb');
      expect(withdrawnDraft.lines.first.quantity, 1);
      expect(withdrawnDraft.withLatestUnitOfProductRemoved('p-unknown'), withdrawnDraft);
    });
  });

  group('validate', () {
    test('requires a product', () {
      expect(const PurchaseDraft(purchasedOn: '2026-12-18').validate(), 'Ajoutez au moins un produit.');
    });

    test('requires a valid total price', () {
      expect(draftWith([etbProduct]).validate(), 'Le prix total est invalide.');
      expect(draftWith([etbProduct]).copyWith(totalPriceText: '12,50').validate(), isNull);
    });

    test('requires every line price when priced per line', () {
      final draft = draftWith([etbProduct, boosterProduct]).copyWith(isPricedPerLine: true);
      expect(draft.validate(), 'Le prix d’une ligne est invalide.');
      final pricedDraft = draft.withLineChanged(1, (line) => line.copyWith(unitPriceText: '40')).withLineChanged(
            2,
            (line) => line.copyWith(unitPriceText: '5'),
          );
      expect(pricedDraft.validate(), isNull);
      expect(pricedDraft.totalPriceCents, 4500);
    });

    test('checks fees and the advanced amount', () {
      final draft = draftWith([etbProduct]).copyWith(totalPriceText: '50');
      expect(draft.copyWith(feesText: 'abc').validate(), 'Les frais sont invalides.');
      expect(draft.copyWith(advancedByPersonId: () => 'person-1').validate(), 'Le montant avancé est invalide.');
      expect(
        draft.copyWith(advancedByPersonId: () => 'person-1', advancedAmountText: '60').validate(),
        'Le montant avancé dépasse le coût de l’achat.',
      );
      expect(draft.copyWith(advancedByPersonId: () => 'person-1', feesText: '10', advancedAmountText: '60').validate(), isNull);
    });
  });

  group('toPurchaseBody', () {
    test('sends one line per unit with the purchase location as default', () {
      final draft = draftWith([etbProduct, etbProduct, gradedProduct])
          .copyWith(totalPriceText: '100', feesText: '', sellerLabel: '  Jean ', purchaseLocationId: () => 'location-home')
          .withLineChanged(
            3,
            (line) => line.copyWith(gradingCompany: ' PSA ', grade: '10', certificateNumber: '', locationId: () => 'location-safe'),
          );
      final purchaseBody = draft.toPurchaseBody();
      expect(purchaseBody['purchasedOn'], '2026-12-18');
      expect(purchaseBody['sellerLabel'], 'Jean');
      expect(purchaseBody['totalPriceCents'], 10000);
      expect(purchaseBody['feesCents'], 0);
      expect(purchaseBody['inTransit'], false);
      expect(purchaseBody['trackingReference'], isNull);
      final lines = (purchaseBody['lines']! as List<Object?>).cast<Map<String, Object?>>();
      expect(lines, hasLength(3));
      expect(lines.first, {
        'productId': 'p-etb',
        'condition': 'sealed-new',
        'gradingCompany': null,
        'grade': null,
        'certificateNumber': null,
        'locationId': 'location-home',
        'allocatedPurchaseCents': null,
      });
      expect(lines.last['gradingCompany'], 'PSA');
      expect(lines.last['grade'], '10');
      expect(lines.last['certificateNumber'], isNull);
      expect(lines.last['locationId'], 'location-safe');
    });

    test('spreads the fees over the line prices when priced per line', () {
      final draft = draftWith([etbProduct, boosterProduct])
          .copyWith(isPricedPerLine: true, feesText: '1', isInTransit: true, trackingReference: ' 6A123 ')
          .withLineChanged(1, (line) => line.copyWith(unitPriceText: '30'))
          .withLineChanged(2, (line) => line.copyWith(unitPriceText: '10'));
      final purchaseBody = draft.toPurchaseBody();
      final lines = (purchaseBody['lines']! as List<Object?>).cast<Map<String, Object?>>();
      expect(purchaseBody['totalPriceCents'], 4000);
      expect(purchaseBody['trackingReference'], '6A123');
      expect([for (final line in lines) line['allocatedPurchaseCents']], [3075, 1025]);
    });
  });

  test('builds the advance debt body only when someone advanced the purchase', () {
    final draft = draftWith([etbProduct]).copyWith(totalPriceText: '50');
    expect(draft.toAdvanceDebtBody('purchase-1'), isNull);
    expect(draft.copyWith(advancedByPersonId: () => 'person-1', advancedAmountText: '20').toAdvanceDebtBody('purchase-1'), {
      'personId': 'person-1',
      'amountCents': 2000,
      'direction': 'i-owe',
      'reason': 'Achat avancé',
      'purchaseId': 'purchase-1',
      'createdOn': '2026-12-18',
    });
  });

  test('keeps only the date and the location after recording', () {
    final draft = draftWith([etbProduct]).copyWith(totalPriceText: '50', sellerLabel: 'Jean', purchaseLocationId: () => 'location-home');
    expect(draft.afterRecording(), const PurchaseDraft(purchasedOn: '2026-12-18', purchaseLocationId: 'location-home'));
  });

  group('allocationPreviewRequest', () {
    test('lists one entry per unit with its line key', () {
      final previewRequest = draftWith([etbProduct, etbProduct, boosterProduct]).copyWith(totalPriceText: '30', feesText: '3').allocationPreviewRequest;
      expect(previewRequest, isNotNull);
      expect(previewRequest!.unitLineKeys, [1, 1, 3]);
      expect(previewRequest.body['totalPriceCents'], 3000);
      expect(previewRequest.body['feesCents'], 300);
      expect((previewRequest.body['lines']! as List<Object?>).length, 3);
    });

    test('is skipped without a total price or when priced per line', () {
      expect(draftWith([etbProduct]).allocationPreviewRequest, isNull);
      expect(draftWith([etbProduct]).copyWith(totalPriceText: '30', isPricedPerLine: true).allocationPreviewRequest, isNull);
      expect(draftWith([etbProduct]).copyWith(totalPriceText: 'abc').allocationPreviewRequest, isNull);
    });

    test('keeps the first unit cost of every line', () {
      expect(firstUnitCostByLineKey([1, 1, 3], [1100, 1100, 1100]), {1: 1100, 3: 1100});
    });
  });
}
