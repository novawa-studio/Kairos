import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_overview.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';

StockValueTotals totals({
  int valuedPurchaseCostCents = 10000,
  int latentGainCents = 1234,
  int approximateItemCount = 0,
  int unvaluedItemCount = 0,
  int valuedItemCount = 2,
}) =>
    StockValueTotals(
      purchaseCostCents: 15000,
      valuedPurchaseCostCents: valuedPurchaseCostCents,
      estimatedValueCents: valuedPurchaseCostCents + latentGainCents,
      latentGainCents: latentGainCents,
      valuedItemCount: valuedItemCount,
      approximateItemCount: approximateItemCount,
      unvaluedItemCount: unvaluedItemCount,
    );

StockValueSnapshot snapshotOn(String snapshotOn, {int valuedPurchaseCostCents = 1000, int estimatedValueCents = 1500}) => StockValueSnapshot(
      snapshotOn: snapshotOn,
      purchaseCostCents: valuedPurchaseCostCents,
      valuedPurchaseCostCents: valuedPurchaseCostCents,
      estimatedValueCents: estimatedValueCents,
    );

void main() {
  test('tones the gain ratio as displayed with one decimal', () {
    expect(describeGainRatioTone(0.1234), GainRatioTone.gain);
    expect(describeGainRatioTone(-0.0006), GainRatioTone.loss);
    expect(describeGainRatioTone(0.0004), GainRatioTone.neutral);
  });

  test('summarises the stock value', () {
    final summary = describeStockValueSummary(totals(approximateItemCount: 2, unvaluedItemCount: 1));

    expect(summary.latentGainPercentText, '+12,3\u00a0%');
    expect(summary.latentGainTone, GainRatioTone.gain);
    expect(summary.heldItemCountText, '3 exemplaires');
    expect(summary.latentGainFootLines, ['≈ 2 estimés d’après un état voisin', '1 sans prix, non compté']);
    expect(describeStockValueSummary(totals(valuedPurchaseCostCents: 0)).latentGainPercentText, isNull);
    expect(describeStockValueSummary(totals(latentGainCents: 4)).latentGainPercentText, '0,0\u00a0%');
    expect(describeStockValueSummary(totals(valuedItemCount: 1)).heldItemCountText, '1 exemplaire');
  });

  test('builds the value chart from the sorted history', () {
    expect(buildStockValueChart(const []).emptyMessage, 'Pas encore d’historique : le premier relevé quotidien arrive à 6 h.');
    expect(buildStockValueChart(const []).lastSnapshotText, isNull);
    final oneDay = buildStockValueChart([snapshotOn('2026-12-17')]);
    expect(oneDay.emptyMessage, 'La courbe apparaîtra après deux jours de relevés.');
    expect(oneDay.lastSnapshotText, 'Dernier relevé quotidien : 17/12/2026');

    final chart = buildStockValueChart([snapshotOn('2026-12-18', estimatedValueCents: 2050), snapshotOn('2026-12-01')]);
    expect(chart.emptyMessage, isNull);
    expect(chart.points.map((point) => formatDayNumber(point.dayNumber)), ['01/12/2026', '18/12/2026']);
    expect(chart.points.last.valueEuros, 20.5);
    expect(chart.points.last.valuedCostEuros, 10);
    expect(chart.lastSnapshotText, 'Dernier relevé quotidien : 18/12/2026');
    expect(chart.showsPointDots, isTrue);
    expect(chart.dayTickInterval, 3);
  });

  test('describes the activity tiles', () {
    final overview = DashboardOverview.fromJson(const {
      'stockValue': <String, dynamic>{},
      'valueHistory': [],
      'recentSales': [],
      'deliveriesInProgress': {'incoming': 2, 'outgoing': 1},
      'debtTotals': {'owedToMeCents': 5000, 'iOweCents': 1250},
    });

    expect(describeDeliveriesInProgress(overview), '2 · 1');
    expect(netDebtCentsOf(overview), 3750);
    expect(describeDebtTotals(overview), 'On me doit 50,00\u00a0€ · Je dois 12,50\u00a0€');
    expect(formatChartEuros(1234.5), '1\u202f234,50\u00a0€');
  });
}
