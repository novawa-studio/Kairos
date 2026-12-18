import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';

int _integerOf(Object? json) => (json as num? ?? 0).toInt();

class StockValueSnapshot extends Equatable {
  const StockValueSnapshot({
    required this.snapshotOn,
    required this.purchaseCostCents,
    required this.valuedPurchaseCostCents,
    required this.estimatedValueCents,
  });

  factory StockValueSnapshot.fromJson(Map<String, dynamic> json) => StockValueSnapshot(
        snapshotOn: json['snapshotOn'] as String,
        purchaseCostCents: _integerOf(json['purchaseCostCents']),
        valuedPurchaseCostCents: _integerOf(json['valuedPurchaseCostCents']),
        estimatedValueCents: _integerOf(json['estimatedValueCents']),
      );

  final String snapshotOn;
  final int purchaseCostCents;
  final int valuedPurchaseCostCents;
  final int estimatedValueCents;

  @override
  List<Object> get props => [snapshotOn, purchaseCostCents, valuedPurchaseCostCents, estimatedValueCents];
}

class DashboardOverview extends Equatable {
  const DashboardOverview({
    required this.stockValue,
    required this.valueHistory,
    required this.recentSales,
    required this.incomingDeliveryCount,
    required this.outgoingDeliveryCount,
    required this.owedToMeCents,
    required this.iOweCents,
  });

  factory DashboardOverview.fromJson(Map<String, dynamic> json) {
    final deliveriesInProgress = json['deliveriesInProgress'] as Map<String, dynamic>? ?? const {};
    final debtTotals = json['debtTotals'] as Map<String, dynamic>? ?? const {};
    return DashboardOverview(
      stockValue: StockValueTotals.fromJson(json['stockValue'] as Map<String, dynamic>? ?? const {}),
      valueHistory: [
        for (final snapshot in (json['valueHistory'] as List<dynamic>? ?? const [])) StockValueSnapshot.fromJson(snapshot as Map<String, dynamic>),
      ],
      recentSales: [for (final sale in (json['recentSales'] as List<dynamic>? ?? const [])) SaleSummary.fromJson(sale as Map<String, dynamic>)],
      incomingDeliveryCount: _integerOf(deliveriesInProgress['incoming']),
      outgoingDeliveryCount: _integerOf(deliveriesInProgress['outgoing']),
      owedToMeCents: _integerOf(debtTotals['owedToMeCents']),
      iOweCents: _integerOf(debtTotals['iOweCents']),
    );
  }

  final StockValueTotals stockValue;
  final List<StockValueSnapshot> valueHistory;
  final List<SaleSummary> recentSales;
  final int incomingDeliveryCount;
  final int outgoingDeliveryCount;
  final int owedToMeCents;
  final int iOweCents;

  @override
  List<Object> get props => [stockValue, valueHistory, recentSales, incomingDeliveryCount, outgoingDeliveryCount, owedToMeCents, iOweCents];
}
