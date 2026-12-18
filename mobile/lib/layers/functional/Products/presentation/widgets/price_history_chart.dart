import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/domain/price_history_chart.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

const int _maximumDayTicks = 8;
const double _dayLabelWidth = 84;
const int _densePointThreshold = 30;
const TextStyle _axisLabelStyle = TextStyle(color: KairosColors.secondaryText, fontSize: 11);

String _formatEuroFigure(double euros) => formatEuros((euros * 100).round());

class PriceHistoryChart extends StatelessWidget {
  const PriceHistoryChart({super.key, required this.chartSeries});

  final List<PriceChartSeries> chartSeries;

  LineChartData _buildChartData({required int firstDay, required int lastDay, required double dayInterval}) => LineChartData(
        minX: firstDay.toDouble(),
        maxX: lastDay.toDouble(),
        gridData: FlGridData(
          getDrawingHorizontalLine: (gridEuros) => const FlLine(color: KairosColors.border, strokeWidth: 1),
          getDrawingVerticalLine: (gridDayNumber) => const FlLine(color: KairosColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: dayInterval,
              getTitlesWidget: (tickDayNumber, titleMeta) => SideTitleWidget(
                meta: titleMeta,
                child: Text(formatUtcDayNumber(tickDayNumber.round()), style: kairosFigureStyle.merge(_axisLabelStyle)),
              ),
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 64,
              getTitlesWidget: (tickEuros, titleMeta) => SideTitleWidget(
                meta: titleMeta,
                child: Text(_formatEuroFigure(tickEuros), style: kairosFigureStyle.merge(_axisLabelStyle)),
              ),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => KairosColors.surfaceVariant,
            tooltipBorder: const BorderSide(color: KairosColors.border),
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipItems: (touchedSpots) {
              final hoveredDates = {for (final touchedSpot in touchedSpots) formatUtcDayNumber(touchedSpot.x.round())}.join(', ');
              return [
                for (final (spotIndex, touchedSpot) in touchedSpots.indexed)
                  LineTooltipItem(
                    '${spotIndex == 0 ? '$hoveredDates\n' : ''}'
                    '${chartSeries[touchedSpot.barIndex].label} : ${_formatEuroFigure(touchedSpot.y)}',
                    TextStyle(color: chartSeries[touchedSpot.barIndex].color, fontSize: 12),
                  ),
              ];
            },
          ),
        ),
        lineBarsData: [
          for (final series in chartSeries)
            LineChartBarData(
              spots: [for (final point in series.points) FlSpot(point.dayNumber.toDouble(), point.euros)],
              color: series.color,
              barWidth: 2,
              isCurved: true,
              curveSmoothness: 0.2,
              preventCurveOverShooting: true,
              dotData: FlDotData(
                show: series.points.length <= _densePointThreshold,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(radius: 3, color: KairosColors.surface, strokeColor: series.color, strokeWidth: 2),
              ),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final emptinessMessage = describeHistoryChartEmptiness(chartSeries);
    if (emptinessMessage != null) {
      return Text(emptinessMessage, style: const TextStyle(color: KairosColors.secondaryText));
    }
    final dayNumbers = [for (final series in chartSeries) for (final point in series.points) point.dayNumber];
    final firstDay = dayNumbers.reduce(math.min);
    final lastDay = dayNumbers.reduce(math.max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Semantics(
          label: 'Historique des prix par source',
          image: true,
          container: true,
          excludeSemantics: true,
          child: SizedBox(
            height: 240,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final dayTickCount = (constraints.maxWidth / _dayLabelWidth).floor().clamp(2, _maximumDayTicks);
                final dayInterval = math.max(1, ((lastDay - firstDay) / (dayTickCount - 1)).ceil()).toDouble();
                return LineChart(_buildChartData(firstDay: firstDay, lastDay: lastDay, dayInterval: dayInterval));
              },
            ),
          ),
        ),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final series in chartSeries)
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: series.color, borderRadius: BorderRadius.circular(2))),
                  Text(series.label, style: const TextStyle(color: KairosColors.secondaryText, fontSize: 12)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
