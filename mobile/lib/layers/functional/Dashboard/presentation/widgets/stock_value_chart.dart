import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_view.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';

class StockValueChartPanel extends StatelessWidget {
  const StockValueChartPanel({super.key, required this.chartView});

  final StockValueChartView chartView;

  @override
  Widget build(BuildContext context) {
    final emptyMessage = chartView.emptyMessage;
    final lastSnapshotText = chartView.lastSnapshotText;
    return KairosPanel(
      title: 'Coût et valeur dans le temps',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (emptyMessage != null)
            Text(emptyMessage, style: const TextStyle(color: KairosColors.secondaryText))
          else ...[
            Semantics(
              label: 'Coût et valeur du stock dans le temps',
              child: SizedBox(height: 220, child: _StockValueLineChart(chartView: chartView)),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 16,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                _LegendEntry(color: KairosColors.secondaryText, label: valuedCostSeriesLabel),
                _LegendEntry(color: KairosColors.primary, label: valueSeriesLabel),
              ],
            ),
          ],
          if (lastSnapshotText != null) ...[
            const SizedBox(height: 12),
            Text(lastSnapshotText, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
          ],
        ],
      ),
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(shape: BoxShape.circle, color: KairosColors.surface, border: Border.all(color: color, width: 2)),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );
}

class _StockValueLineChart extends StatelessWidget {
  const _StockValueLineChart({required this.chartView});

  final StockValueChartView chartView;

  LineChartBarData _seriesOf({required List<FlSpot> spots, required Color color, required bool isDashed, required bool isFilled}) =>
      LineChartBarData(
        spots: spots,
        color: color,
        barWidth: 2,
        isCurved: true,
        curveSmoothness: 0.2,
        preventCurveOverShooting: true,
        dashArray: isDashed ? const [5, 5] : null,
        dotData: FlDotData(
          show: chartView.showsPointDots,
          getDotPainter: (spot, percent, bar, index) =>
              FlDotCirclePainter(radius: 3, color: KairosColors.surface, strokeColor: color, strokeWidth: 2),
        ),
        belowBarData: BarAreaData(
          show: isFilled,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withAlpha(0x47), color.withAlpha(0)],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final points = chartView.points;
    const axisLabelStyle = TextStyle(fontSize: 10, color: KairosColors.secondaryText);
    return LineChart(
      LineChartData(
        minX: points.first.dayNumber.toDouble(),
        maxX: points.last.dayNumber.toDouble(),
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (gridLineEuros) => const FlLine(color: KairosColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 72,
              getTitlesWidget: (tickEuros, meta) => SideTitleWidget(meta: meta, child: Text(formatChartEuros(tickEuros), style: axisLabelStyle)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: chartView.dayTickInterval,
              getTitlesWidget: (tickDayNumber, meta) =>
                  SideTitleWidget(meta: meta, child: Text(formatDayNumber(tickDayNumber.round()), style: axisLabelStyle)),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            maxContentWidth: 240,
            fitInsideHorizontally: true,
            getTooltipColor: (touchedSpot) => KairosColors.surfaceVariant,
            getTooltipItems: (touchedSpots) => [
              for (final (index, touchedSpot) in touchedSpots.indexed)
                LineTooltipItem(
                  '${index == 0 ? '${formatDayNumber(touchedSpot.x.round())}\n' : ''}'
                  '${touchedSpot.barIndex == 0 ? valuedCostSeriesLabel : valueSeriesLabel} : ${formatChartEuros(touchedSpot.y)}',
                  const TextStyle(color: KairosColors.text, fontSize: 12),
                  textAlign: TextAlign.left,
                ),
            ],
          ),
        ),
        lineBarsData: [
          _seriesOf(
            spots: [for (final point in points) FlSpot(point.dayNumber.toDouble(), point.valuedCostEuros)],
            color: KairosColors.secondaryText,
            isDashed: true,
            isFilled: false,
          ),
          _seriesOf(
            spots: [for (final point in points) FlSpot(point.dayNumber.toDouble(), point.valueEuros)],
            color: KairosColors.primary,
            isDashed: false,
            isFilled: true,
          ),
        ],
      ),
    );
  }
}
