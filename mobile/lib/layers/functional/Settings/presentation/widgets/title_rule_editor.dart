import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/choice_field.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/keywords_field.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

class TitleRuleEditor extends StatefulWidget {
  const TitleRuleEditor({super.key, required this.editedRule, required this.initialPriority});

  final EditedTitleRule editedRule;
  final int initialPriority;

  @override
  State<TitleRuleEditor> createState() => _TitleRuleEditorState();
}

class _TitleRuleEditorState extends State<TitleRuleEditor> {
  final _pendingKeywordController = TextEditingController();
  late final TextEditingController _priorityController = TextEditingController(text: '${widget.initialPriority}');

  @override
  void dispose() {
    _pendingKeywordController.dispose();
    _priorityController.dispose();
    super.dispose();
  }

  Future<void> _saveEditedRule() async {
    final pendingKeywordText = _pendingKeywordController.text;
    _pendingKeywordController.clear();
    await context.read<ConditionMappingsCubit>().saveEditedRule(pendingKeywordText: pendingKeywordText, priorityText: _priorityController.text);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ConditionMappingsCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KeywordsField(
            keywords: widget.editedRule.keywords,
            pendingKeywordController: _pendingKeywordController,
            onKeywordAdded: cubit.addEditedRuleKeyword,
            onKeywordRemoved: cubit.removeEditedRuleKeyword,
            isDense: true,
          ),
          const SizedBox(height: 8),
          ChoiceField<ConditionCode>(
            label: 'État Kairos',
            selected: widget.editedRule.kairosCondition,
            choices: conditionsOfCategory(widget.editedRule.category),
            labelOf: (condition) => condition.label,
            onSelected: cubit.selectEditedRuleCondition,
            isDense: true,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _priorityController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Priorité', isDense: true),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: cubit.cancelEditingRule, child: const Text('Annuler')),
              const SizedBox(width: 8),
              FilledButton(onPressed: _saveEditedRule, child: const Text('Enregistrer')),
            ],
          ),
        ],
      ),
    );
  }
}
