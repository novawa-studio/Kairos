import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/domain/price_history_chart.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

PriceHistoryPoint historyPointOf(String source, String condition, String observedOn, String observedAt, int figureCents) => PriceHistoryPoint(
      source: source,
      condition: condition,
      gradingCompany: null,
      grade: null,
      observedOn: observedOn,
      observedAt: observedAt,
      figureCents: figureCents,
    );

void main() {
  final sealedNewColumn = buildPriceColumns(ProductCategory.pokemonSealed, const []).first;

  test('keeps the latest point of each day per source for the selected column', () {
    final chartSeries = buildHistoryChartSeries([
      historyPointOf('cardmarket', 'sealed-new', '2026-12-02', '2026-12-02T08:00:00Z', 4000),
      historyPointOf('ebay', 'sealed-new', '2026-12-01', '2026-12-01T08:00:00Z', 5000),
      historyPointOf('ebay', 'sealed-new', '2026-12-01', '2026-12-01T18:00:00Z', 5100),
      historyPointOf('ebay', 'sealed-new', '2026-12-03', '2026-12-03T08:00:00Z', 5300),
      historyPointOf('ebay', 'opened-complete', '2026-12-03', '2026-12-03T08:00:00Z', 1),
    ], sealedNewColumn);
    expect([for (final series in chartSeries) series.label], ['eBay', 'Cardmarket']);
    expect([for (final point in chartSeries.first.points) point.euros], [51.0, 53.0]);
    expect(formatUtcDayNumber(chartSeries.first.points.first.dayNumber), '01/12/2026');
    expect(describeHistoryChartEmptiness(chartSeries), isNull);
  });

  test('explains why no curve is drawn', () {
    expect(buildHistoryChartSeries(const [], null), isEmpty);
    expect(describeHistoryChartEmptiness(const []), 'Aucun historique pour cet état.');
    final singleDaySeries = buildHistoryChartSeries([
      historyPointOf('ebay', 'sealed-new', '2026-12-01', '2026-12-01T08:00:00Z', 5000),
      historyPointOf('cardmarket', 'sealed-new', '2026-12-01', '2026-12-01T08:00:00Z', 4000),
    ], sealedNewColumn);
    expect(describeHistoryChartEmptiness(singleDaySeries), 'La courbe apparaîtra après deux jours de relevés.');
  });
}
