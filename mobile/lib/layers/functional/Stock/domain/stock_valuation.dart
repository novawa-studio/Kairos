import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

int _integerOf(Object? json) => (json as num? ?? 0).toInt();

class StockItemValuation extends Equatable {
  const StockItemValuation({required this.valueCents, required this.isApproximate, required this.usedCondition});

  factory StockItemValuation.fromJson(Map<String, dynamic> json) => StockItemValuation(
        valueCents: (json['valueCents'] as num?)?.toInt(),
        isApproximate: json['approximate'] as bool? ?? false,
        usedCondition: json['usedCondition'] as String?,
      );

  final int? valueCents;
  final bool isApproximate;
  final String? usedCondition;

  @override
  List<Object?> get props => [valueCents, isApproximate, usedCondition];
}

class StockValueTotals extends Equatable {
  const StockValueTotals({
    required this.purchaseCostCents,
    required this.valuedPurchaseCostCents,
    required this.estimatedValueCents,
    required this.latentGainCents,
    required this.valuedItemCount,
    required this.approximateItemCount,
    required this.unvaluedItemCount,
  });

  factory StockValueTotals.fromJson(Map<String, dynamic> json) => StockValueTotals(
        purchaseCostCents: _integerOf(json['purchaseCostCents']),
        valuedPurchaseCostCents: _integerOf(json['valuedPurchaseCostCents']),
        estimatedValueCents: _integerOf(json['estimatedValueCents']),
        latentGainCents: _integerOf(json['latentGainCents']),
        valuedItemCount: _integerOf(json['valuedItemCount']),
        approximateItemCount: _integerOf(json['approximateItemCount']),
        unvaluedItemCount: _integerOf(json['unvaluedItemCount']),
      );

  final int purchaseCostCents;
  final int valuedPurchaseCostCents;
  final int estimatedValueCents;
  final int latentGainCents;
  final int valuedItemCount;
  final int approximateItemCount;
  final int unvaluedItemCount;

  @override
  List<Object> get props => [
        purchaseCostCents, valuedPurchaseCostCents, estimatedValueCents, latentGainCents, valuedItemCount, approximateItemCount,
        unvaluedItemCount,
      ];
}

class StockValueOverview extends Equatable {
  const StockValueOverview({required this.totals, required this.valuationsByStockItemId});

  factory StockValueOverview.fromJson(Map<String, dynamic> json) => StockValueOverview(
        totals: StockValueTotals.fromJson(json),
        valuationsByStockItemId: {
          for (final valuedItem in (json['items'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>())
            valuedItem['stockItemId'] as String: StockItemValuation.fromJson(valuedItem['valuation'] as Map<String, dynamic>),
        },
      );

  final StockValueTotals totals;
  final Map<String, StockItemValuation> valuationsByStockItemId;

  @override
  List<Object> get props => [totals, valuationsByStockItemId];
}

enum StockItemValueState { notApplicable, noPrice, valued }

class StockItemValueDescription extends Equatable {
  const StockItemValueDescription({
    required this.state,
    this.valueCents,
    this.gainCents,
    this.isApproximate = false,
    this.approximateTooltip,
  });

  const StockItemValueDescription.notApplicable() : this(state: StockItemValueState.notApplicable);

  const StockItemValueDescription.noPrice() : this(state: StockItemValueState.noPrice);

  final StockItemValueState state;
  final int? valueCents;
  final int? gainCents;
  final bool isApproximate;
  final String? approximateTooltip;

  String get displayedText => switch (state) {
        StockItemValueState.notApplicable => '—',
        StockItemValueState.noPrice => 'pas de prix',
        StockItemValueState.valued => '${isApproximate ? '≈ ' : ''}${formatEuros(valueCents ?? 0)}',
      };

  @override
  List<Object?> get props => [state, valueCents, gainCents, isApproximate, approximateTooltip];
}

StockItemValueDescription describeStockItemValue(StockItemValuation? valuation, int allocatedPurchaseCents, {required bool isHeld}) {
  if (!isHeld) {
    return const StockItemValueDescription.notApplicable();
  }
  final valueCents = valuation?.valueCents;
  if (valuation == null || valueCents == null) {
    return const StockItemValueDescription.noPrice();
  }
  final usedCondition = valuation.usedCondition;
  return StockItemValueDescription(
    state: StockItemValueState.valued,
    valueCents: valueCents,
    gainCents: valueCents - allocatedPurchaseCents,
    isApproximate: valuation.isApproximate,
    approximateTooltip:
        valuation.isApproximate && usedCondition != null ? 'estimé à partir de l’état ${describeConditionUsed(usedCondition)}' : null,
  );
}
