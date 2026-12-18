import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_valuation.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_item_value_text.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_tags.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/signed_amount.dart';

class StockMoneyLine extends StatelessWidget {
  const StockMoneyLine({super.key, required this.purchasePriceCents, required this.valueDescription, this.gainCents});

  final int purchasePriceCents;
  final StockItemValueDescription valueDescription;
  final int? gainCents;

  @override
  Widget build(BuildContext context) {
    final unitGainCents = gainCents;
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Achat ${formatEuros(purchasePriceCents)}', style: kairosFigureStyle.copyWith(color: KairosColors.secondaryText)),
        StockItemValueText(valueDescription),
        if (unitGainCents != null) SignedAmount(unitGainCents),
      ],
    );
  }
}

class SelectionCheckbox extends StatelessWidget {
  const SelectionCheckbox({super.key, required this.label, required this.isChecked, required this.onChanged, this.isTristate = false});

  final String label;
  final bool? isChecked;
  final VoidCallback onChanged;
  final bool isTristate;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        child: Checkbox(value: isChecked, tristate: isTristate, onChanged: (_) => onChanged()),
      );
}

class StockUnitCard extends StatelessWidget {
  const StockUnitCard({
    super.key,
    required this.row,
    required this.isSelecting,
    required this.isSelected,
    required this.onOpen,
    required this.onToggleSelection,
  });

  final StockItemListRow row;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onOpen;
  final VoidCallback onToggleSelection;

  @override
  Widget build(BuildContext context) {
    final cardStatusText = row.cardStatusText;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isSelecting ? onToggleSelection : onOpen,
        onLongPress: onToggleSelection,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isSelecting)
                SelectionCheckbox(label: 'Sélectionner ${row.productName}', isChecked: isSelected, onChanged: onToggleSelection),
              ProductThumbnail(category: row.productCategory, imageUrl: row.productImageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(row.productName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConditionTag(text: row.conditionText, tone: row.conditionTone),
                        if (cardStatusText != null) OutlinedTag(cardStatusText),
                        Text(row.locationText, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    StockMoneyLine(purchasePriceCents: row.purchasePriceCents, valueDescription: row.valueDescription, gainCents: row.gainCents),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
