import 'package:flutter/material.dart';

class KeywordsField extends StatelessWidget {
  const KeywordsField({
    super.key,
    required this.keywords,
    required this.pendingKeywordController,
    required this.onKeywordAdded,
    required this.onKeywordRemoved,
    this.isDense = false,
  });

  final List<String> keywords;
  final TextEditingController pendingKeywordController;
  final ValueChanged<String> onKeywordAdded;
  final ValueChanged<String> onKeywordRemoved;
  final bool isDense;

  void _commitPendingKeyword() {
    onKeywordAdded(pendingKeywordController.text);
    pendingKeywordController.clear();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: pendingKeywordController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _commitPendingKeyword(),
            onEditingComplete: () {},
            decoration: InputDecoration(
              labelText: 'Mots-clés',
              isDense: isDense,
              suffixIcon: IconButton(tooltip: 'Ajouter le mot-clé', icon: const Icon(Icons.add), onPressed: _commitPendingKeyword),
            ),
          ),
          if (keywords.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final keyword in keywords)
                  InputChip(
                    label: Text(keyword),
                    deleteButtonTooltipMessage: 'Retirer $keyword',
                    onDeleted: () => onKeywordRemoved(keyword),
                  ),
              ],
            ),
          ],
        ],
      );
}
