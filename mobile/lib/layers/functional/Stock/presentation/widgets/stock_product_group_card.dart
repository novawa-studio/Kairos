import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_product_groups.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_tags.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_unit_card.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class StockProductGroupCard extends StatelessWidget {
  const StockProductGroupCard({
    super.key,
    required this.group,
    required this.isExpanded,
    required this.isSelecting,
    required this.selectedStockItemIds,
    required this.onOpenUnit,
    required this.onToggleUnit,
    required this.onToggleGroup,
    required this.onToggleExpansion,
  });

  final StockProductGroup group;
  final bool isExpanded;
  final bool isSelecting;
  final List<String> selectedStockItemIds;
  final ValueChanged<String> onOpenUnit;
  final ValueChanged<String> onToggleUnit;
  final VoidCallback onToggleGroup;
  final VoidCallback onToggleExpansion;

  @override
  Widget build(BuildContext context) {
    final unitCount = group.units.length;
    final cardStatusText = group.cardStatusText;
    final groupSelection = groupSelectionStateOf(selectedStockItemIds, group.unitIds);
    final VoidCallback? onCardTap = isSelecting ? onToggleGroup : (unitCount == 1 ? () => onOpenUnit(group.units.single.id) : null);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onCardTap,
            onLongPress: onToggleGroup,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isSelecting)
                    SelectionCheckbox(
                      label: 'Sélectionner ${group.productName}',
                      isTristate: true,
                      isChecked: switch (groupSelection) {
                        GroupSelectionState.all => true,
                        GroupSelectionState.some => null,
                        GroupSelectionState.none => false,
                      },
                      onChanged: onToggleGroup,
                    ),
                  ProductThumbnail(category: group.productCategory, imageUrl: group.productImageUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(group.productName, style: const TextStyle(fontWeight: FontWeight.w600))),
                            if (unitCount > 1) ...[const SizedBox(width: 8), OutlinedTag('×$unitCount')],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ConditionTag(text: group.conditionText, tone: group.conditionTone),
                            if (cardStatusText != null) OutlinedTag(cardStatusText),
                            Text(group.locationText, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        StockMoneyLine(
                          purchasePriceCents: group.purchasePriceCents,
                          valueDescription: group.valueDescription,
                          gainCents: group.valueDescription.gainCents,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (unitCount > 1) ...[
            const Divider(),
            TextButton.icon(
              onPressed: onToggleExpansion,
              icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
              label: Text(isExpanded ? 'Masquer les exemplaires' : 'Voir les $unitCount exemplaires'),
            ),
          ],
          if (unitCount > 1 && isExpanded)
            for (final unit in group.units) ...[
              const Divider(),
              _StockUnitLine(
                unit: unit,
                isSelecting: isSelecting,
                isSelected: selectedStockItemIds.contains(unit.id),
                onOpen: () => onOpenUnit(unit.id),
                onToggleSelection: () => onToggleUnit(unit.id),
              ),
            ],
        ],
      ),
    );
  }
}

class _StockUnitLine extends StatelessWidget {
  const _StockUnitLine({
    required this.unit,
    required this.isSelecting,
    required this.isSelected,
    required this.onOpen,
    required this.onToggleSelection,
  });

  final StockItemListRow unit;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback onOpen;
  final VoidCallback onToggleSelection;

  @override
  Widget build(BuildContext context) {
    final cardStatusText = unit.cardStatusText;
    return InkWell(
      onTap: isSelecting ? onToggleSelection : onOpen,
      onLongPress: onToggleSelection,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Row(
          children: [
            if (isSelecting)
              SelectionCheckbox(label: 'Sélectionner ${unit.productName}', isChecked: isSelected, onChanged: onToggleSelection),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Acheté le ${unit.purchasedOnText}', style: const TextStyle(fontSize: 13)),
                      ConditionTag(text: unit.conditionText, tone: unit.conditionTone, isSmall: true),
                      if (cardStatusText != null) OutlinedTag(cardStatusText, isSmall: true),
                      Text(unit.locationText, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  StockMoneyLine(purchasePriceCents: unit.purchasePriceCents, valueDescription: unit.valueDescription, gainCents: unit.gainCents),
                ],
              ),
            ),
            if (!isSelecting) const Icon(Icons.chevron_right, color: KairosColors.secondaryText),
          ],
        ),
      ),
    );
  }
}
