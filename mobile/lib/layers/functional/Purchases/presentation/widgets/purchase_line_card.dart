import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Purchases/domain/purchase_draft.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/bound_fields.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

class PurchaseLineCard extends StatelessWidget {
  const PurchaseLineCard({super.key, required this.line, required this.formState});

  final PurchaseFormLine line;
  final PurchaseFormState formState;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PurchaseFormCubit>();
    final isLocked = formState.isLocked;
    final isPricedPerLine = formState.draft.isPricedPerLine;
    final unitCostPreview = formState.unitCostPreviewOf(line);
    final productName = line.product.name;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: KairosColors.surfaceVariant,
        border: Border.all(color: KairosColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              ProductThumbnail(category: line.product.category, size: 40),
              Expanded(child: Text(productName, style: const TextStyle(fontWeight: FontWeight.w600))),
              IconButton(
                tooltip: 'Retirer $productName',
                icon: const Icon(Icons.delete_outline),
                onPressed: isLocked ? null : () => cubit.removeLine(line.lineKey),
              ),
            ],
          ),
          if (!line.isGraded || isPricedPerLine || unitCostPreview != null)
            Row(
              spacing: 12,
              children: [
                if (!line.isGraded) ...[
                  IconButton.filledTonal(
                    tooltip: 'Un exemplaire de moins de $productName',
                    icon: const Icon(Icons.remove),
                    onPressed: isLocked || line.quantity <= 1 ? null : () => cubit.decrementQuantity(line.lineKey),
                  ),
                  Semantics(liveRegion: true, child: Text('${line.quantity}', style: kairosFigureStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w600))),
                  IconButton.filledTonal(
                    tooltip: 'Un exemplaire de plus de $productName',
                    icon: const Icon(Icons.add),
                    onPressed: isLocked ? null : () => cubit.incrementQuantity(line.lineKey),
                  ),
                ],
                if (isPricedPerLine)
                  Expanded(
                    child: BoundMoneyField(
                      text: line.unitPriceText,
                      label: 'Prix unitaire',
                      enabled: !isLocked,
                      onChanged: (unitPriceText) => cubit.changeLine(line.lineKey, (current) => current.copyWith(unitPriceText: unitPriceText)),
                    ),
                  )
                else if (unitCostPreview != null)
                  Expanded(child: Text(unitCostPreview, textAlign: TextAlign.end, style: const TextStyle(color: KairosColors.secondaryText))),
              ],
            ),
          if (line.isGraded) ...[
            _GradingCompanyField(
              text: line.gradingCompany,
              suggestions: formState.gradingCompanySuggestions,
              enabled: !isLocked,
              onChanged: (gradingCompany) => cubit.changeLine(line.lineKey, (current) => current.copyWith(gradingCompany: gradingCompany)),
            ),
            BoundTextField(
              text: line.grade,
              label: 'Note',
              maxLength: 10,
              enabled: !isLocked,
              onChanged: (grade) => cubit.changeLine(line.lineKey, (current) => current.copyWith(grade: grade)),
            ),
            BoundTextField(
              text: line.certificateNumber,
              label: 'Numéro de certificat',
              enabled: !isLocked,
              onChanged: (certificateNumber) =>
                  cubit.changeLine(line.lineKey, (current) => current.copyWith(certificateNumber: certificateNumber)),
            ),
          ],
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
              title: const Text('Détails'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              children: [
                DropdownButtonFormField<ConditionCode>(
                  key: ValueKey('condition|${line.lineKey}|${line.condition.code}'),
                  initialValue: line.condition,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'État'),
                  items: [for (final condition in line.conditionOptions) DropdownMenuItem(value: condition, child: Text(condition.label))],
                  onChanged: isLocked
                      ? null
                      : (condition) {
                          if (condition != null) cubit.changeLine(line.lineKey, (current) => current.copyWith(condition: condition));
                        },
                ),
                const SizedBox(height: 12),
                ClearableDropdownField(
                  label: 'Lieu',
                  placeholder: 'Lieu de l’achat',
                  rows: formState.locations,
                  selectedRowId: line.locationId,
                  enabled: !isLocked,
                  onChanged: (locationId) => cubit.changeLine(line.lineKey, (current) => current.copyWith(locationId: () => locationId)),
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradingCompanyField extends StatelessWidget {
  const _GradingCompanyField({required this.text, required this.suggestions, required this.enabled, required this.onChanged});

  final String text;
  final List<String> suggestions;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Autocomplete<String>(
        initialValue: TextEditingValue(text: text),
        optionsBuilder: (typedValue) {
          final foldedText = foldAccentsAndCase(typedValue.text.trim());
          return suggestions.where((suggestion) => foldAccentsAndCase(suggestion).contains(foldedText));
        },
        onSelected: onChanged,
        fieldViewBuilder: (context, textController, focusNode, onFieldSubmitted) => TextField(
          controller: textController,
          focusNode: focusNode,
          readOnly: !enabled,
          decoration: const InputDecoration(labelText: 'Société de gradation'),
          onChanged: onChanged,
          onSubmitted: (_) => onFieldSubmitted(),
        ),
      );
}
