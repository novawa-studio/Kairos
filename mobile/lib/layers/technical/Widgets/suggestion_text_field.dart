import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class SuggestionTextField extends StatefulWidget {
  const SuggestionTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.suggestions,
    this.onChanged,
    this.enabled = true,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final List<String> suggestions;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final int? maxLength;

  @override
  State<SuggestionTextField> createState() => _SuggestionTextFieldState();
}

class _SuggestionTextFieldState extends State<SuggestionTextField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  Iterable<String> _matchingSuggestions(TextEditingValue typedValue) {
    final typedText = foldAccentsAndCase(typedValue.text.trim());
    return widget.suggestions.where((suggestion) => foldAccentsAndCase(suggestion).contains(typedText));
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
        textEditingController: widget.controller,
        focusNode: _focusNode,
        optionsBuilder: _matchingSuggestions,
        onSelected: (suggestion) => widget.onChanged?.call(suggestion),
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) => TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: widget.enabled,
          maxLength: widget.maxLength,
          onChanged: widget.onChanged,
          onSubmitted: (_) => onFieldSubmitted(),
          decoration: InputDecoration(labelText: widget.label, suffixIcon: const Icon(Icons.arrow_drop_down)),
        ),
        optionsViewBuilder: (context, onSelected, matchingSuggestions) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: KairosColors.surfaceVariant,
            elevation: 4,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final suggestion in matchingSuggestions) ListTile(dense: true, title: Text(suggestion), onTap: () => onSelected(suggestion)),
                ],
              ),
            ),
          ),
        ),
      );
}
