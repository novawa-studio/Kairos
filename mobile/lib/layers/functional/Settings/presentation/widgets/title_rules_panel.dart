import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/domain/condition_rules.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/choice_field.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/keywords_field.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/title_rule_editor.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';

class TitleRulesPanel extends StatefulWidget {
  const TitleRulesPanel({super.key});

  @override
  State<TitleRulesPanel> createState() => _TitleRulesPanelState();
}

class _TitleRulesPanelState extends State<TitleRulesPanel> {
  final _pendingKeywordController = TextEditingController();
  final _priorityController = TextEditingController(text: '10');

  @override
  void dispose() {
    _pendingKeywordController.dispose();
    _priorityController.dispose();
    super.dispose();
  }

  Future<void> _addRule() async {
    final pendingKeywordText = _pendingKeywordController.text;
    _pendingKeywordController.clear();
    await context.read<ConditionMappingsCubit>().addRule(pendingKeywordText: pendingKeywordText, priorityText: _priorityController.text);
  }

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'Règles sur le titre',
        child: BlocBuilder<ConditionMappingsCubit, ConditionMappingsState>(
          builder: (context, mappingsState) {
            final cubit = context.read<ConditionMappingsCubit>();
            final rules = mappingsState.catalogue.rules;
            final editedRule = mappingsState.editedRule;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(titleRulesHelpText, style: TextStyle(color: KairosColors.secondaryText, fontSize: 13)),
                const SizedBox(height: 12),
                ChoiceField<ProductCategory>(
                  label: 'Catégorie',
                  selected: mappingsState.newRuleCategory,
                  choices: ProductCategory.values,
                  labelOf: (category) => category.label,
                  onSelected: cubit.selectNewRuleCategory,
                ),
                const SizedBox(height: 12),
                KeywordsField(
                  keywords: mappingsState.newRuleKeywords,
                  pendingKeywordController: _pendingKeywordController,
                  onKeywordAdded: cubit.addNewRuleKeyword,
                  onKeywordRemoved: cubit.removeNewRuleKeyword,
                ),
                const SizedBox(height: 12),
                ChoiceField<ConditionCode>(
                  label: 'État Kairos',
                  selected: mappingsState.newRuleCondition,
                  choices: conditionsOfCategory(mappingsState.newRuleCategory),
                  labelOf: (condition) => condition.label,
                  onSelected: cubit.selectNewRuleCondition,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priorityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Priorité'),
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: FilledButton(onPressed: _addRule, child: const Text('Ajouter'))),
                const SizedBox(height: 8),
                if (mappingsState.hasLoaded && !mappingsState.isLoading && rules.isEmpty)
                  const EmptyMessage('Aucune règle.')
                else
                  for (final rule in rules)
                    if (editedRule != null && editedRule.id == rule.id)
                      TitleRuleEditor(key: ValueKey('edited-${rule.id}'), editedRule: editedRule, initialPriority: rule.priority)
                    else
                      ListTile(
                        key: ValueKey(rule.id),
                        contentPadding: EdgeInsets.zero,
                        title: Text(describeTitleRule(rule)),
                        subtitle: Text(describeTitleRuleOutcome(rule)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Modifier la règle ${describeRuleKeywords(rule)}',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => cubit.startEditingRule(rule),
                            ),
                            IconButton(
                              tooltip: 'Supprimer la règle ${describeRuleKeywords(rule)}',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => cubit.deleteRule(rule),
                            ),
                          ],
                        ),
                      ),
              ],
            );
          },
        ),
      );
}
