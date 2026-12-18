import 'package:flutter/material.dart';

class SelectOption<T> {
  const SelectOption(this.choice, this.label);

  final T choice;
  final String label;
}

class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.selection,
    required this.options,
    required this.onChanged,
    this.isClearable = false,
    this.helperText,
    this.prefixIcon,
    this.enabled = true,
  });

  final String label;
  final T? selection;
  final List<SelectOption<T>> options;
  final ValueChanged<T?> onChanged;
  final bool isClearable;
  final String? helperText;
  final IconData? prefixIcon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final selectedChoice = options.any((option) => option.choice == selection) ? selection : null;
    return DropdownButtonFormField<T>(
      key: ValueKey<(String, Object?)>((label, selectedChoice)),
      initialValue: selectedChoice,
      isDense: true,
      isExpanded: true,
      onChanged: enabled ? onChanged : null,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        helperMaxLines: 2,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
        suffixIcon: isClearable && selectedChoice != null && enabled
            ? IconButton(tooltip: 'Effacer $label', icon: const Icon(Icons.close, size: 18), onPressed: () => onChanged(null))
            : null,
      ),
      items: [
        for (final option in options) DropdownMenuItem<T>(value: option.choice, child: Text(option.label, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
