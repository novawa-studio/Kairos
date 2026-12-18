import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class StockSelectionBar extends StatelessWidget {
  const StockSelectionBar({
    super.key,
    required this.selectedCount,
    required this.canSell,
    required this.onRelocate,
    required this.onSell,
    required this.onFinish,
  });

  final int selectedCount;
  final bool canSell;
  final VoidCallback onRelocate;
  final VoidCallback onSell;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        label: 'Exemplaires sélectionnés',
        child: Material(
          color: KairosColors.surface,
          child: Container(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: KairosColors.border))),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(describeSelectionCount(selectedCount), style: const TextStyle(fontWeight: FontWeight.w600))),
                    TextButton(onPressed: onFinish, child: const Text('Terminer')),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: selectedCount == 0 ? null : onRelocate,
                        icon: const Icon(Icons.place_outlined),
                        label: const Text('Changer de lieu'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: canSell ? onSell : null,
                        icon: const Icon(Icons.sell_outlined),
                        label: const Text('Vendre'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
