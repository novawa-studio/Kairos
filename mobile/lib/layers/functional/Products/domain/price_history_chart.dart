import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';

class PriceChartPoint extends Equatable {
  const PriceChartPoint({required this.dayNumber, required this.euros});

  final int dayNumber;
  final double euros;

  @override
  List<Object> get props => [dayNumber, euros];
}

class PriceChartSeries extends Equatable {
  const PriceChartSeries({required this.label, required this.color, required this.points});

  final String label;
  final Color color;
  final List<PriceChartPoint> points;

  @override
  List<Object> get props => [label, color, points];
}

const String noHistoryMessage = 'Aucun historique pour cet état.';
const String curveNeedsTwoDaysMessage = 'La courbe apparaîtra après deux jours de relevés.';
const int _minimumChartDayCount = 2;

List<PriceChartSeries> buildHistoryChartSeries(List<PriceHistoryPoint> history, PriceColumn? selectedColumn) {
  if (selectedColumn == null) {
    return const [];
  }
  final selectedPoints = history.where((historyPoint) => columnKeyOf(historyPoint) == selectedColumn.key).toList();
  final chartSeries = <PriceChartSeries>[];
  for (final sourceRow in priceSourceRows) {
    final latestPointByDay = <String, PriceHistoryPoint>{};
    for (final historyPoint in selectedPoints.where((candidatePoint) => candidatePoint.source == sourceRow.source)) {
      final knownPoint = latestPointByDay[historyPoint.observedOn];
      if (knownPoint == null || DateTime.parse(historyPoint.observedAt).isAfter(DateTime.parse(knownPoint.observedAt))) {
        latestPointByDay[historyPoint.observedOn] = historyPoint;
      }
    }
    final sourcePoints = latestPointByDay.values.toList()..sort((left, right) => left.observedOn.compareTo(right.observedOn));
    if (sourcePoints.isNotEmpty) {
      chartSeries.add(PriceChartSeries(
        label: sourceRow.label,
        color: sourceRow.color,
        points: [
          for (final historyPoint in sourcePoints)
            PriceChartPoint(dayNumber: dayNumberOfCalendarDate(historyPoint.observedOn), euros: historyPoint.figureCents / 100),
        ],
      ));
    }
  }
  return chartSeries;
}

bool hasEnoughDaysToDrawCurve(List<PriceChartSeries> chartSeries) =>
    {for (final series in chartSeries) for (final point in series.points) point.dayNumber}.length >= _minimumChartDayCount;

String? describeHistoryChartEmptiness(List<PriceChartSeries> chartSeries) {
  if (chartSeries.isEmpty) {
    return noHistoryMessage;
  }
  return hasEnoughDaysToDrawCurve(chartSeries) ? null : curveNeedsTwoDaysMessage;
}
