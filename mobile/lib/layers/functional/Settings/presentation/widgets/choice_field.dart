import 'package:flutter/material.dart';

class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.selected,
    required this.choices,
    required this.labelOf,
    required this.onSelected,
    this.isDense = false,
  });

  final String label;
  final T selected;
  final List<T> choices;
  final String Function(T choice) labelOf;
  final ValueChanged<T> onSelected;
  final bool isDense;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        key: ValueKey(selected),
        initialValue: selected,
        isExpanded: true,
        isDense: isDense,
        decoration: InputDecoration(labelText: label, isDense: isDense),
        items: [
          for (final choice in choices) DropdownMenuItem(value: choice, child: Text(labelOf(choice), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (choice) {
          if (choice != null && choice != selected) onSelected(choice);
        },
      );
}
