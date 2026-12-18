import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';
import 'package:kairos/layers/technical/Widgets/money_field.dart';

mixin _BoundControllerState<BoundWidget extends StatefulWidget> on State<BoundWidget> {
  late final TextEditingController boundController = TextEditingController(text: boundText);

  String get boundText;

  void keepControllerInSync() {
    if (boundController.text != boundText) {
      boundController.text = boundText;
    }
  }

  @override
  void dispose() {
    boundController.dispose();
    super.dispose();
  }
}

class BoundTextField extends StatefulWidget {
  const BoundTextField({
    super.key,
    required this.text,
    required this.label,
    required this.onChanged,
    this.enabled = true,
    this.maxLength,
    this.keyboardType,
    this.helperText,
  });

  final String text;
  final String label;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final int? maxLength;
  final TextInputType? keyboardType;
  final String? helperText;

  @override
  State<BoundTextField> createState() => _BoundTextFieldState();
}

class _BoundTextFieldState extends State<BoundTextField> with _BoundControllerState<BoundTextField> {
  @override
  String get boundText => widget.text;

  @override
  void didUpdateWidget(covariant BoundTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    keepControllerInSync();
  }

  @override
  Widget build(BuildContext context) => TextField(
        controller: boundController,
        readOnly: !widget.enabled,
        keyboardType: widget.keyboardType,
        maxLength: widget.maxLength,
        maxLengthEnforcement: widget.maxLength == null ? null : MaxLengthEnforcement.enforced,
        decoration: InputDecoration(labelText: widget.label, helperText: widget.helperText, counterText: ''),
        onChanged: widget.onChanged,
      );
}

class BoundMoneyField extends StatefulWidget {
  const BoundMoneyField({super.key, required this.text, required this.label, required this.onChanged, this.enabled = true});

  final String text;
  final String label;
  final ValueChanged<String> onChanged;
  final bool enabled;

  @override
  State<BoundMoneyField> createState() => _BoundMoneyFieldState();
}

class _BoundMoneyFieldState extends State<BoundMoneyField> with _BoundControllerState<BoundMoneyField> {
  @override
  String get boundText => widget.text;

  @override
  void initState() {
    super.initState();
    boundController.addListener(_reportTypedText);
  }

  void _reportTypedText() {
    if (boundController.text != widget.text) {
      widget.onChanged(boundController.text);
    }
  }

  @override
  void didUpdateWidget(covariant BoundMoneyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    keepControllerInSync();
  }

  @override
  Widget build(BuildContext context) => MoneyField(
        controller: boundController,
        label: widget.label,
        enabled: widget.enabled,
      );
}

class ClearableDropdownField extends StatelessWidget {
  const ClearableDropdownField({
    super.key,
    required this.label,
    required this.rows,
    required this.selectedRowId,
    required this.onChanged,
    this.placeholder,
    this.enabled = true,
  });

  final String label;
  final List<LabelledRow> rows;
  final String? selectedRowId;
  final ValueChanged<String?> onChanged;
  final String? placeholder;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final knownSelection = rows.any((row) => row.id == selectedRowId) ? selectedRowId : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('$label|$knownSelection|${rows.length}'),
      initialValue: knownSelection,
      isExpanded: true,
      hint: placeholder == null ? null : Text(placeholder!),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: placeholder == null ? null : FloatingLabelBehavior.always,
        suffixIcon: knownSelection == null || !enabled
            ? null
            : IconButton(tooltip: 'Effacer : $label', icon: const Icon(Icons.clear), onPressed: () => onChanged(null)),
      ),
      items: [for (final row in rows) DropdownMenuItem(value: row.id, child: Text(row.text, overflow: TextOverflow.ellipsis))],
      onChanged: enabled ? onChanged : null,
    );
  }
}
