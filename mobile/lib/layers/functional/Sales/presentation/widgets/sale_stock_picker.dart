import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_stock_groups.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';

class SaleStockPicker extends StatelessWidget {
  const SaleStockPicker({
    super.key,
    required this.pickableGroups,
    required this.chosenGroups,
    required this.isLocked,
    required this.onAddUnit,
    required this.onRemoveUnit,
    required this.onRemoveGroup,
  });

  final List<PickableSaleStockGroup> pickableGroups;
  final List<ChosenSaleStockGroup> chosenGroups;
  final bool isLocked;
  final ValueChanged<String> onAddUnit;
  final ValueChanged<String> onRemoveUnit;
  final ValueChanged<String> onRemoveGroup;

  Future<void> _openPicker(BuildContext context) async {
    final pickedGroupKey = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _PickableGroupsSheet(pickableGroups: pickableGroups),
    );
    if (pickedGroupKey != null) {
      onAddUnit(pickedGroupKey);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: isLocked ? null : () => _openPicker(context),
            child: InputDecorator(
              isEmpty: true,
              decoration: InputDecoration(
                labelText: 'Ajouter un exemplaire',
                enabled: !isLocked,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: const Icon(Icons.arrow_drop_down),
              ),
              child: const SizedBox.shrink(),
            ),
          ),
          if (chosenGroups.isNotEmpty) ...[
            const SizedBox(height: 8),
            Semantics(
              container: true,
              label: 'Exemplaires vendus',
              child: Column(
                children: [
                  for (final chosenGroup in chosenGroups)
                    _ChosenGroupRow(
                      key: ValueKey(chosenGroup.group.groupKey),
                      chosenGroup: chosenGroup,
                      isLocked: isLocked,
                      onAddUnit: () => onAddUnit(chosenGroup.group.groupKey),
                      onRemoveUnit: () => onRemoveUnit(chosenGroup.group.groupKey),
                      onRemoveGroup: () => onRemoveGroup(chosenGroup.group.groupKey),
                    ),
                ],
              ),
            ),
          ],
        ],
      );
}

class _ChosenGroupRow extends StatelessWidget {
  const _ChosenGroupRow({
    super.key,
    required this.chosenGroup,
    required this.isLocked,
    required this.onAddUnit,
    required this.onRemoveUnit,
    required this.onRemoveGroup,
  });

  final ChosenSaleStockGroup chosenGroup;
  final bool isLocked;
  final VoidCallback onAddUnit;
  final VoidCallback onRemoveUnit;
  final VoidCallback onRemoveGroup;

  @override
  Widget build(BuildContext context) {
    final title = chosenGroup.group.title;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(title)),
          IconButton.filledTonal(
            tooltip: 'Un exemplaire de moins de $title',
            visualDensity: VisualDensity.compact,
            onPressed: isLocked || !chosenGroup.canRemoveUnit ? null : onRemoveUnit,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 28,
            child: Semantics(
              liveRegion: true,
              child: Text('${chosenGroup.selectedCount}', textAlign: TextAlign.center, style: kairosFigureStyle),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Un exemplaire de plus de $title',
            visualDensity: VisualDensity.compact,
            onPressed: isLocked || !chosenGroup.canAddUnit ? null : onAddUnit,
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: 'Retirer $title',
            visualDensity: VisualDensity.compact,
            onPressed: isLocked ? null : onRemoveGroup,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class _PickableGroupsSheet extends StatefulWidget {
  const _PickableGroupsSheet({required this.pickableGroups});

  final List<PickableSaleStockGroup> pickableGroups;

  @override
  State<_PickableGroupsSheet> createState() => _PickableGroupsSheetState();
}

class _PickableGroupsSheetState extends State<_PickableGroupsSheet> {
  String _searchText = '';

  @override
  Widget build(BuildContext context) {
    final foldedSearch = foldAccentsAndCase(_searchText.trim());
    final matchingGroups =
        widget.pickableGroups.where((pickableGroup) => foldAccentsAndCase(pickableGroup.group.title).contains(foldedSearch)).toList();
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: (searchText) => setState(() => _searchText = searchText),
                  decoration: const InputDecoration(
                    labelText: 'Ajouter un exemplaire',
                    hintText: 'Rechercher dans le stock',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
              ),
              if (matchingGroups.isEmpty)
                const EmptyMessage('Aucun exemplaire en stock.')
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final pickableGroup in matchingGroups)
                        ListTile(
                          title: Text(pickableGroup.group.title),
                          subtitle: Text(pickableGroup.subtitle, style: const TextStyle(color: KairosColors.secondaryText)),
                          onTap: () => Navigator.of(context).pop(pickableGroup.group.groupKey),
                        ),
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
