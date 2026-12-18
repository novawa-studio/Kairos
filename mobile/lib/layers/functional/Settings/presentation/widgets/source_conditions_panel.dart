import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/domain/condition_rules.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/choice_field.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';

class SourceConditionsPanel extends StatefulWidget {
  const SourceConditionsPanel({super.key});

  @override
  State<SourceConditionsPanel> createState() => _SourceConditionsPanelState();
}

class _SourceConditionsPanelState extends State<SourceConditionsPanel> {
  final _sourceController = TextEditingController(text: 'ebay');
  final _sourceConditionController = TextEditingController();

  @override
  void dispose() {
    _sourceController.dispose();
    _sourceConditionController.dispose();
    super.dispose();
  }

  Future<void> _addMapping() async {
    final isAdded = await context
        .read<ConditionMappingsCubit>()
        .addMapping(sourceText: _sourceController.text, sourceConditionText: _sourceConditionController.text);
    if (isAdded && mounted) {
      _sourceConditionController.clear();
    }
  }

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'États des sources',
        child: BlocBuilder<ConditionMappingsCubit, ConditionMappingsState>(
          builder: (context, mappingsState) {
            final cubit = context.read<ConditionMappingsCubit>();
            final mappings = mappingsState.catalogue.mappings;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ChoiceField<ProductCategory>(
                  label: 'Catégorie',
                  selected: mappingsState.newMappingCategory,
                  choices: ProductCategory.values,
                  labelOf: (category) => category.label,
                  onSelected: cubit.selectNewMappingCategory,
                ),
                const SizedBox(height: 12),
                TextField(controller: _sourceController, decoration: const InputDecoration(labelText: 'Source')),
                const SizedBox(height: 12),
                TextField(controller: _sourceConditionController, decoration: const InputDecoration(labelText: 'État de la source')),
                const SizedBox(height: 12),
                ChoiceField<ConditionCode>(
                  label: 'État Kairos',
                  selected: mappingsState.newMappingCondition,
                  choices: conditionsOfCategory(mappingsState.newMappingCategory),
                  labelOf: (condition) => condition.label,
                  onSelected: cubit.selectNewMappingCondition,
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: _addMapping, child: const Text('Ajouter'))),
                const SizedBox(height: 8),
                if (mappingsState.hasLoaded && !mappingsState.isLoading && mappings.isEmpty)
                  const EmptyMessage('Aucune correspondance.')
                else
                  for (final mapping in mappings)
                    _MappingRow(key: ValueKey('${mapping.category.code}/${mapping.source}/${mapping.sourceCondition}'), mapping: mapping),
              ],
            );
          },
        ),
      );
}

class _MappingRow extends StatelessWidget {
  const _MappingRow({super.key, required this.mapping});

  final ConditionMapping mapping;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ConditionMappingsCubit>();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(describeConditionMapping(mapping)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  label: 'État Kairos de ${mapping.sourceCondition}',
                  container: true,
                  child: ChoiceField<ConditionCode>(
                    label: 'État Kairos',
                    selected: mapping.kairosCondition,
                    choices: conditionsOfCategory(mapping.category),
                    labelOf: (condition) => condition.label,
                    onSelected: (condition) => cubit.changeMappingCondition(mapping, condition),
                    isDense: true,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Supprimer la correspondance ${mapping.sourceCondition}',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => cubit.deleteMapping(mapping),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
