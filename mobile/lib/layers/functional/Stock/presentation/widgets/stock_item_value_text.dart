import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

class StockItemValueText extends StatelessWidget {
  const StockItemValueText(this.valueDescription, {super.key});

  final StockItemValueDescription valueDescription;

  @override
  Widget build(BuildContext context) {
    final valueText = Text(
      valueDescription.displayedText,
      style: kairosFigureStyle.copyWith(
        color: valueDescription.state == StockItemValueState.valued ? null : KairosColors.secondaryText,
      ),
    );
    final approximateTooltip = valueDescription.approximateTooltip;
    return approximateTooltip == null ? valueText : Tooltip(message: approximateTooltip, triggerMode: TooltipTriggerMode.tap, child: valueText);
  }
}
