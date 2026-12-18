import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/domain/allocate_cents.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

String? _trimmedTextOrNull(String text) => text.trim().isEmpty ? null : text.trim();

int? parseFeesCents(String feesText) => feesText.trim().isEmpty ? 0 : parseEuroInput(feesText);

class PurchaseFormLine extends Equatable {
  const PurchaseFormLine({
    required this.lineKey,
    required this.product,
    required this.quantity,
    required this.condition,
    this.gradingCompany = '',
    this.grade = '',
    this.certificateNumber = '',
    this.locationId,
    this.unitPriceText = '',
  });

  factory PurchaseFormLine.startedFor(ProductReference product, {required int lineKey}) =>
      PurchaseFormLine(lineKey: lineKey, product: product, quantity: 1, condition: conditionsOfCategory(product.category).first);

  final int lineKey;
  final ProductReference product;
  final int quantity;
  final ConditionCode condition;
  final String gradingCompany;
  final String grade;
  final String certificateNumber;
  final String? locationId;
  final String unitPriceText;

  bool get isGraded => product.category == ProductCategory.gradedCard;

  List<ConditionCode> get conditionOptions => conditionsOfCategory(product.category);

  String? get submittedGradingCompany => isGraded ? _trimmedTextOrNull(gradingCompany) : null;

  String? get submittedGrade => isGraded ? _trimmedTextOrNull(grade) : null;

  String? get submittedCertificateNumber => isGraded ? _trimmedTextOrNull(certificateNumber) : null;

  PurchaseFormLine copyWith({
    int? quantity,
    ConditionCode? condition,
    String? gradingCompany,
    String? grade,
    String? certificateNumber,
    ValueGetter<String?>? locationId,
    String? unitPriceText,
  }) =>
      PurchaseFormLine(
        lineKey: lineKey,
        product: product,
        quantity: quantity ?? this.quantity,
        condition: condition ?? this.condition,
        gradingCompany: gradingCompany ?? this.gradingCompany,
        grade: grade ?? this.grade,
        certificateNumber: certificateNumber ?? this.certificateNumber,
        locationId: locationId == null ? this.locationId : locationId(),
        unitPriceText: unitPriceText ?? this.unitPriceText,
      );

  @override
  List<Object?> get props => [lineKey, product, quantity, condition, gradingCompany, grade, certificateNumber, locationId, unitPriceText];
}

class AllocationPreviewRequest extends Equatable {
  const AllocationPreviewRequest({required this.body, required this.unitLineKeys});

  final Map<String, Object?> body;
  final List<int> unitLineKeys;

  String get signature => jsonEncode(body);

  @override
  List<Object> get props => [signature, unitLineKeys];
}

Map<int, int> firstUnitCostByLineKey(List<int> unitLineKeys, List<int> allocatedPurchaseCents) {
  final unitCostsByLineKey = <int, int>{};
  for (final (position, lineKey) in unitLineKeys.indexed) {
    if (!unitCostsByLineKey.containsKey(lineKey) && position < allocatedPurchaseCents.length) {
      unitCostsByLineKey[lineKey] = allocatedPurchaseCents[position];
    }
  }
  return unitCostsByLineKey;
}

class PurchaseDraft extends Equatable {
  const PurchaseDraft({
    required this.purchasedOn,
    this.lines = const [],
    this.purchaseLocationId,
    this.sellerLabel = '',
    this.totalPriceText = '',
    this.feesText = '',
    this.isPricedPerLine = false,
    this.isInTransit = false,
    this.trackingReference = '',
    this.advancedByPersonId,
    this.advancedAmountText = '',
  });

  final List<PurchaseFormLine> lines;
  final String purchasedOn;
  final String? purchaseLocationId;
  final String sellerLabel;
  final String totalPriceText;
  final String feesText;
  final bool isPricedPerLine;
  final bool isInTransit;
  final String trackingReference;
  final String? advancedByPersonId;
  final String advancedAmountText;

  int get unitCount => lines.fold<int>(0, (count, line) => count + line.quantity);

  List<PurchaseFormLine> get _units => [for (final line in lines) for (var unit = 0; unit < line.quantity; unit++) line];

  int? get linesTotalCents {
    var totalCents = 0;
    for (final line in lines) {
      final unitPriceCents = parseEuroInput(line.unitPriceText);
      if (unitPriceCents == null) {
        return null;
      }
      totalCents += unitPriceCents * line.quantity;
    }
    return totalCents;
  }

  int? get totalPriceCents => isPricedPerLine ? linesTotalCents : parseEuroInput(totalPriceText);

  String? validate() {
    if (lines.isEmpty) {
      return 'Ajoutez au moins un produit.';
    }
    final purchaseTotalCents = totalPriceCents;
    if (purchaseTotalCents == null) {
      return isPricedPerLine ? 'Le prix d’une ligne est invalide.' : 'Le prix total est invalide.';
    }
    final feesCents = parseFeesCents(feesText);
    if (feesCents == null) {
      return 'Les frais sont invalides.';
    }
    if (advancedByPersonId != null) {
      final advancedAmountCents = parseEuroInput(advancedAmountText);
      if (advancedAmountCents == null || advancedAmountCents == 0) {
        return 'Le montant avancé est invalide.';
      }
      if (advancedAmountCents > purchaseTotalCents + feesCents) {
        return 'Le montant avancé dépasse le coût de l’achat.';
      }
    }
    return null;
  }

  AllocationPreviewRequest? get allocationPreviewRequest {
    if (isPricedPerLine || lines.isEmpty || totalPriceText.trim().isEmpty) {
      return null;
    }
    final purchaseTotalCents = parseEuroInput(totalPriceText);
    final feesCents = parseFeesCents(feesText);
    if (purchaseTotalCents == null || feesCents == null) {
      return null;
    }
    final units = _units;
    return AllocationPreviewRequest(
      body: {
        'totalPriceCents': purchaseTotalCents,
        'feesCents': feesCents,
        'lines': [
          for (final unit in units)
            {
              'productId': unit.product.id,
              'condition': unit.condition.code,
              'gradingCompany': unit.submittedGradingCompany,
              'grade': unit.submittedGrade,
            },
        ],
      },
      unitLineKeys: [for (final unit in units) unit.lineKey],
    );
  }

  Map<String, Object?> toPurchaseBody() {
    final units = _units;
    final feesCents = parseFeesCents(feesText) ?? 0;
    final unitCostsCents =
        isPricedPerLine ? allocateUnitCostsCents([for (final unit in units) parseEuroInput(unit.unitPriceText) ?? 0], feesCents) : null;
    return {
      'purchasedOn': purchasedOn,
      'sellerLabel': _trimmedTextOrNull(sellerLabel),
      'totalPriceCents': totalPriceCents,
      'feesCents': feesCents,
      'trackingReference': isInTransit ? _trimmedTextOrNull(trackingReference) : null,
      'inTransit': isInTransit,
      'lines': [
        for (final (position, unit) in units.indexed)
          {
            'productId': unit.product.id,
            'condition': unit.condition.code,
            'gradingCompany': unit.submittedGradingCompany,
            'grade': unit.submittedGrade,
            'certificateNumber': unit.submittedCertificateNumber,
            'locationId': unit.locationId ?? purchaseLocationId,
            'allocatedPurchaseCents': unitCostsCents?[position],
          },
      ],
    };
  }

  Map<String, Object?>? toAdvanceDebtBody(String purchaseId) {
    final personId = advancedByPersonId;
    if (personId == null) {
      return null;
    }
    return {
      'personId': personId,
      'amountCents': parseEuroInput(advancedAmountText),
      'direction': 'i-owe',
      'reason': 'Achat avancé',
      'purchaseId': purchaseId,
      'createdOn': purchasedOn,
    };
  }

  PurchaseDraft afterRecording() => PurchaseDraft(purchasedOn: purchasedOn, purchaseLocationId: purchaseLocationId);

  PurchaseDraft withProductAdded(ProductReference product, {required int newLineKey}) {
    if (product.category != ProductCategory.gradedCard) {
      final mergeableLine = lines.lastWhereOrNull((line) => line.product.id == product.id);
      if (mergeableLine != null) {
        return withLine(mergeableLine.copyWith(quantity: mergeableLine.quantity + 1));
      }
    }
    return copyWith(lines: [...lines, PurchaseFormLine.startedFor(product, lineKey: newLineKey)]);
  }

  PurchaseDraft withLine(PurchaseFormLine changedLine) =>
      copyWith(lines: [for (final line in lines) line.lineKey == changedLine.lineKey ? changedLine : line]);

  PurchaseDraft withLineChanged(int lineKey, PurchaseFormLine Function(PurchaseFormLine line) change) =>
      copyWith(lines: [for (final line in lines) line.lineKey == lineKey ? change(line) : line]);

  PurchaseDraft withOneUnitMore(int lineKey) =>
      withLineChanged(lineKey, (line) => line.isGraded ? line : line.copyWith(quantity: line.quantity + 1));

  PurchaseDraft withoutLine(int lineKey) => copyWith(lines: [for (final line in lines) if (line.lineKey != lineKey) line]);

  PurchaseDraft withOneUnitLess(int lineKey) {
    final decrementedLine = lines.where((line) => line.lineKey == lineKey).firstOrNull;
    if (decrementedLine == null) {
      return this;
    }
    return decrementedLine.quantity > 1 ? withLine(decrementedLine.copyWith(quantity: decrementedLine.quantity - 1)) : withoutLine(lineKey);
  }

  PurchaseDraft withLatestUnitOfProductRemoved(String productId) {
    final latestLine = lines.lastWhereOrNull((line) => line.product.id == productId);
    return latestLine == null ? this : withOneUnitLess(latestLine.lineKey);
  }

  PurchaseDraft copyWith({
    List<PurchaseFormLine>? lines,
    String? purchasedOn,
    ValueGetter<String?>? purchaseLocationId,
    String? sellerLabel,
    String? totalPriceText,
    String? feesText,
    bool? isPricedPerLine,
    bool? isInTransit,
    String? trackingReference,
    ValueGetter<String?>? advancedByPersonId,
    String? advancedAmountText,
  }) =>
      PurchaseDraft(
        lines: lines ?? this.lines,
        purchasedOn: purchasedOn ?? this.purchasedOn,
        purchaseLocationId: purchaseLocationId == null ? this.purchaseLocationId : purchaseLocationId(),
        sellerLabel: sellerLabel ?? this.sellerLabel,
        totalPriceText: totalPriceText ?? this.totalPriceText,
        feesText: feesText ?? this.feesText,
        isPricedPerLine: isPricedPerLine ?? this.isPricedPerLine,
        isInTransit: isInTransit ?? this.isInTransit,
        trackingReference: trackingReference ?? this.trackingReference,
        advancedByPersonId: advancedByPersonId == null ? this.advancedByPersonId : advancedByPersonId(),
        advancedAmountText: advancedAmountText ?? this.advancedAmountText,
      );

  @override
  List<Object?> get props => [
        lines, purchasedOn, purchaseLocationId, sellerLabel, totalPriceText, feesText, isPricedPerLine, isInTransit, trackingReference,
        advancedByPersonId, advancedAmountText,
      ];
}

List<int> allocateUnitCostsCents(List<int> unitPricesCents, int feesCents) {
  final feeSharesCents = allocateCents(feesCents, unitPricesCents);
  return [for (final (position, unitPriceCents) in unitPricesCents.indexed) unitPriceCents + feeSharesCents[position]];
}

extension _LastMatch<Entry> on List<Entry> {
  Entry? lastWhereOrNull(bool Function(Entry entry) test) {
    for (var position = length - 1; position >= 0; position--) {
      if (test(this[position])) return this[position];
    }
    return null;
  }
}
