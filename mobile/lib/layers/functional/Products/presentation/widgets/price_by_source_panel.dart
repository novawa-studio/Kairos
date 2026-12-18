import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';

class PriceBySourcePanel extends StatelessWidget {
  const PriceBySourcePanel({
    super.key,
    required this.columns,
    required this.rows,
    required this.selectedColumnKey,
    required this.highlightedSnapshotId,
    required this.cardReferences,
    required this.isRefreshPending,
    required this.onColumnSelected,
    required this.onCellOpened,
  });

  final List<PriceColumn> columns;
  final List<PriceRow> rows;
  final String? selectedColumnKey;
  final String? highlightedSnapshotId;
  final List<CardReference> cardReferences;
  final bool isRefreshPending;
  final ValueChanged<String> onColumnSelected;
  final ValueChanged<PriceCell> onCellOpened;

  @override
  Widget build(BuildContext context) {
    final selectedColumnIndex = columns.indexWhere((column) => column.key == selectedColumnKey);
    final selectedColumnLabel = selectedColumnIndex < 0 ? '' : columns[selectedColumnIndex].label;
    return KairosPanel(
      title: 'Prix par source',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text('Touchez un prix pour voir les annonces retenues', style: TextStyle(color: KairosColors.secondaryText, fontSize: 12)),
          if (isRefreshPending)
            const Align(
              alignment: Alignment.centerLeft,
              child: Chip(avatar: Icon(Icons.schedule, size: 18), label: Text('Relevé en attente'), visualDensity: VisualDensity.compact),
            ),
          if (columns.isEmpty)
            const Text('Aucun prix relevé.', style: TextStyle(color: KairosColors.secondaryText))
          else ...[
            Semantics(
              label: 'État affiché',
              container: true,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final column in columns)
                      ChoiceChip(
                        label: Text(column.label),
                        selected: column.key == selectedColumnKey,
                        onSelected: (_) => onColumnSelected(column.key),
                      ),
                  ],
                ),
              ),
            ),
            Column(
              children: [
                for (final (rowIndex, row) in rows.indexed) ...[
                  if (rowIndex > 0) const Divider(),
                  _PriceSourceLine(
                    row: row,
                    priceCell: selectedColumnIndex < 0 ? null : row.cells[selectedColumnIndex],
                    columnLabel: selectedColumnLabel,
                    isHighlighted: selectedColumnIndex >= 0 && row.cells[selectedColumnIndex]?.snapshotId == highlightedSnapshotId,
                    onCellOpened: onCellOpened,
                  ),
                ],
              ],
            ),
          ],
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              const Text('Référence carte brute', style: TextStyle(color: KairosColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
              if (cardReferences.isEmpty) const Text('—'),
              for (final cardReference in cardReferences) Text(describeCardReference(cardReference)),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceSourceLine extends StatelessWidget {
  const _PriceSourceLine({
    required this.row,
    required this.priceCell,
    required this.columnLabel,
    required this.isHighlighted,
    required this.onCellOpened,
  });

  final PriceRow row;
  final PriceCell? priceCell;
  final String columnLabel;
  final bool isHighlighted;
  final ValueChanged<PriceCell> onCellOpened;

  @override
  Widget build(BuildContext context) {
    final sourceLabel = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: row.source.color, borderRadius: BorderRadius.circular(3))),
        Text(row.source.label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
    final shownCell = priceCell;
    if (shownCell == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [sourceLabel, const Spacer(), const Text('—', style: TextStyle(color: KairosColors.secondaryText))]),
      );
    }
    return Semantics(
      label: describePriceCellForAccessibility(row.source.label, columnLabel, shownCell),
      button: true,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onCellOpened(shownCell),
        borderRadius: BorderRadius.circular(8),
        child: Opacity(
          opacity: shownCell.isStale ? 0.55 : 1,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: isHighlighted
                ? BoxDecoration(border: Border.all(color: KairosColors.primary, width: 1.5), borderRadius: BorderRadius.circular(8))
                : null,
            child: Row(
              spacing: 8,
              children: [
                sourceLabel,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(formatEuros(shownCell.figureCents), style: kairosFigureStyle.copyWith(fontWeight: FontWeight.w600)),
                      Text(describePriceCellNote(shownCell), style: const TextStyle(color: KairosColors.secondaryText, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: KairosColors.secondaryText),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
