import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/functional/Products/domain/product_holdings.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

Color? _gainColorOf(int? gainCents) {
  if (gainCents == null || gainCents == 0) {
    return null;
  }
  return gainCents > 0 ? KairosColors.success : KairosColors.error;
}

class ProductValueFigures extends StatelessWidget {
  const ProductValueFigures({
    super.key,
    required this.selectedColumn,
    required this.retainedValueDescription,
    required this.holdingsSummary,
    required this.gainPerItemCents,
  });

  final PriceColumn? selectedColumn;
  final RetainedValueDescription retainedValueDescription;
  final ProductHoldingsSummary holdingsSummary;
  final int? gainPerItemCents;

  @override
  Widget build(BuildContext context) {
    final averagePurchaseCents = holdingsSummary.averagePurchaseCents;
    final gainCents = gainPerItemCents;
    final columnLabel = selectedColumn?.label;
    return Semantics(
      label: 'Valeur et plus-value',
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _FigureCard(
            label: 'Valeur retenue${columnLabel == null ? '' : ' · $columnLabel'}',
            figure: _RetainedValueFigure(retainedValueDescription: retainedValueDescription),
            foot: retainedValueDescription.hasPrice ? 'valeur retenue, comme dans le stock' : 'Aucun prix récent pour cet état',
            isHero: true,
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(
                  child: _FigureCard(
                    label: 'Mon prix d’achat moyen',
                    figure: Text(averagePurchaseCents == null ? '—' : formatEuros(averagePurchaseCents), style: _figureStyle(18)),
                    foot: holdingsSummary.heldInColumnCount > 0
                        ? pluralizeFrench(holdingsSummary.heldInColumnCount, 'exemplaire')
                        : 'Aucun exemplaire en stock dans cet état',
                  ),
                ),
                Expanded(
                  child: _FigureCard(
                    label: 'Plus-value',
                    figure: Text(
                      gainCents == null ? '—' : formatSignedEuros(gainCents),
                      style: _figureStyle(18).copyWith(color: _gainColorOf(gainCents)),
                    ),
                    foot: 'par exemplaire (coût moyen)',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _figureStyle(double fontSize) => kairosFigureStyle.copyWith(fontSize: fontSize, fontWeight: FontWeight.w700);

class _RetainedValueFigure extends StatelessWidget {
  const _RetainedValueFigure({required this.retainedValueDescription});

  final RetainedValueDescription retainedValueDescription;

  @override
  Widget build(BuildContext context) {
    if (!retainedValueDescription.hasPrice) {
      return const Text('pas de prix', style: TextStyle(color: KairosColors.secondaryText, fontSize: 18));
    }
    final figure = Text(
      retainedValueDescription.figureText,
      style: _figureStyle(26).copyWith(
        decoration: retainedValueDescription.isApproximate ? TextDecoration.underline : null,
        decorationStyle: TextDecorationStyle.dashed,
        decorationColor: KairosColors.secondaryText,
      ),
    );
    final approximateTooltip = retainedValueDescription.approximateTooltip;
    return approximateTooltip == null ? figure : Tooltip(message: approximateTooltip, triggerMode: TooltipTriggerMode.tap, child: figure);
  }
}

class _FigureCard extends StatelessWidget {
  const _FigureCard({required this.label, required this.figure, required this.foot, this.isHero = false});

  final String label;
  final Widget figure;
  final String foot;
  final bool isHero;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: EdgeInsets.all(isHero ? 16 : 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(label, style: const TextStyle(color: KairosColors.secondaryText, fontSize: 13)),
              figure,
              Text(foot, style: const TextStyle(color: KairosColors.secondaryText, fontSize: 12)),
            ],
          ),
        ),
      );
}
