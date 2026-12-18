import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.isRequired = false,
    this.helperText,
    this.onChanged,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final bool isRequired;
  final String? helperText;
  final ValueChanged<int?>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, suffixText: '€', helperText: helperText),
        onChanged: onChanged == null ? null : (typedAmount) => onChanged!(parseEuroInput(typedAmount)),
        validator: (typedAmount) {
          final text = typedAmount ?? '';
          if (text.trim().isEmpty) {
            return isRequired ? 'Montant requis' : null;
          }
          return parseEuroInput(text) == null ? 'Montant invalide' : null;
        },
      );
}

int? centsOfMoneyField(TextEditingController controller) => parseEuroInput(controller.text);
