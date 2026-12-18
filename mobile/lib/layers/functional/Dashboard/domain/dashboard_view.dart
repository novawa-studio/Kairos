import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_overview.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

enum GainRatioTone { gain, loss, neutral }

GainRatioTone describeGainRatioTone(double ratio) {
  final displayedRatioSteps = (ratio * 1000).round();
  if (displayedRatioSteps == 0) {
    return GainRatioTone.neutral;
  }
  return displayedRatioSteps > 0 ? GainRatioTone.gain : GainRatioTone.loss;
}

class StockValueSummaryView extends Equatable {
  const StockValueSummaryView({
    required this.estimatedValueCents,
    required this.latentGainPercentText,
    required this.latentGainTone,
    required this.purchaseCostCents,
    required this.heldItemCountText,
    required this.latentGainCents,
    required this.latentGainFootLines,
  });

  final int estimatedValueCents;
  final String? latentGainPercentText;
  final GainRatioTone latentGainTone;
  final int purchaseCostCents;
  final String heldItemCountText;
  final int latentGainCents;
  final List<String> latentGainFootLines;

  @override
  List<Object?> get props => [
        estimatedValueCents, latentGainPercentText, latentGainTone, purchaseCostCents, heldItemCountText, latentGainCents,
        latentGainFootLines,
      ];
}

StockValueSummaryView describeStockValueSummary(StockValueTotals stockValue) {
  final heldItemCount = stockValue.valuedItemCount + stockValue.unvaluedItemCount;
  final latentGainRatio =
      stockValue.valuedPurchaseCostCents > 0 ? stockValue.latentGainCents / stockValue.valuedPurchaseCostCents : null;
  final latentGainTone = latentGainRatio == null ? GainRatioTone.neutral : describeGainRatioTone(latentGainRatio);
  return StockValueSummaryView(
    estimatedValueCents: stockValue.estimatedValueCents,
    latentGainPercentText:
        latentGainRatio == null ? null : formatSignedPercent(latentGainTone == GainRatioTone.neutral ? 0 : latentGainRatio),
    latentGainTone: latentGainTone,
    purchaseCostCents: stockValue.purchaseCostCents,
    heldItemCountText: pluralizeFrench(heldItemCount, 'exemplaire'),
    latentGainCents: stockValue.latentGainCents,
    latentGainFootLines: [
      if (stockValue.approximateItemCount > 0) '≈ ${pluralizeFrench(stockValue.approximateItemCount, 'estimé')} d’après un état voisin',
      if (stockValue.unvaluedItemCount > 0) describeUnpricedCount(stockValue.unvaluedItemCount),
    ],
  );
}

String describeDeliveriesInProgress(DashboardOverview overview) => '${overview.incomingDeliveryCount} · ${overview.outgoingDeliveryCount}';

int netDebtCentsOf(DashboardOverview overview) => overview.owedToMeCents - overview.iOweCents;

String describeDebtTotals(DashboardOverview overview) =>
    'On me doit ${formatEuros(overview.owedToMeCents)} · Je dois ${formatEuros(overview.iOweCents)}';

const int _millisecondsPerDay = 86400000;

int dayNumberOf(String calendarDate) {
  final parsedDate = DateTime.parse(calendarDate);
  return DateTime.utc(parsedDate.year, parsedDate.month, parsedDate.day).millisecondsSinceEpoch ~/ _millisecondsPerDay;
}

String formatDayNumber(int dayNumber) {
  final day = DateTime.fromMillisecondsSinceEpoch(dayNumber * _millisecondsPerDay, isUtc: true);
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(day.day)}/${twoDigits(day.month)}/${day.year}';
}

class StockValueChartPoint extends Equatable {
  const StockValueChartPoint({required this.dayNumber, required this.valuedCostEuros, required this.valueEuros});

  final int dayNumber;
  final double valuedCostEuros;
  final double valueEuros;

  @override
  List<Object> get props => [dayNumber, valuedCostEuros, valueEuros];
}

class StockValueChartView extends Equatable {
  const StockValueChartView({required this.points, required this.emptyMessage, required this.lastSnapshotText});

  final List<StockValueChartPoint> points;
  final String? emptyMessage;
  final String? lastSnapshotText;

  bool get showsPointDots => points.length <= 30;

  double get dayTickInterval {
    if (points.isEmpty) return 1;
    final daySpan = points.last.dayNumber - points.first.dayNumber;
    return daySpan <= 7 ? 1 : (daySpan / 7).ceilToDouble();
  }

  @override
  List<Object?> get props => [points, emptyMessage, lastSnapshotText];
}

const String valuedCostSeriesLabel = 'Coût des exemplaires valorisés';
const String valueSeriesLabel = 'Valeur';

StockValueChartView buildStockValueChart(List<StockValueSnapshot> valueHistory) {
  final sortedHistory = [...valueHistory]..sort((left, right) => left.snapshotOn.compareTo(right.snapshotOn));
  final distinctDayCount = sortedHistory.map((snapshot) => snapshot.snapshotOn).toSet().length;
  return StockValueChartView(
    points: [
      for (final snapshot in sortedHistory)
        StockValueChartPoint(
          dayNumber: dayNumberOf(snapshot.snapshotOn),
          valuedCostEuros: snapshot.valuedPurchaseCostCents / 100,
          valueEuros: snapshot.estimatedValueCents / 100,
        ),
    ],
    emptyMessage: switch (distinctDayCount) {
      0 => 'Pas encore d’historique : le premier relevé quotidien arrive à 6 h.',
      1 => 'La courbe apparaîtra après deux jours de relevés.',
      _ => null,
    },
    lastSnapshotText: sortedHistory.isEmpty ? null : 'Dernier relevé quotidien : ${formatDayNumber(dayNumberOf(sortedHistory.last.snapshotOn))}',
  );
}

String formatChartEuros(double euros) => formatEuros((euros * 100).round());
