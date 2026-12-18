import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item_detail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';
import 'package:kairos/layers/technical/Widgets/select_field.dart';
import 'package:kairos/layers/technical/Widgets/suggestion_text_field.dart';

class StockItemEditForm extends StatefulWidget {
  const StockItemEditForm({
    super.key,
    required this.stockItem,
    required this.locations,
    required this.gradingCompanies,
    required this.isSaving,
    required this.onSave,
  });

  final StockItem stockItem;
  final List<LabelledRow> locations;
  final List<String> gradingCompanies;
  final bool isSaving;
  final ValueChanged<StockItemEditedValues> onSave;

  @override
  State<StockItemEditForm> createState() => _StockItemEditFormState();
}

class _StockItemEditFormState extends State<StockItemEditForm> {
  late final StockItemEditedValues _initialValues = StockItemEditedValues.of(widget.stockItem);
  late String _condition = _initialValues.condition;
  late String? _locationId = _initialValues.locationId;
  late final TextEditingController _gradingCompanyController = TextEditingController(text: _initialValues.gradingCompany);
  late final TextEditingController _gradeController = TextEditingController(text: _initialValues.grade);
  late final TextEditingController _certificateNumberController = TextEditingController(text: _initialValues.certificateNumber);
  late final TextEditingController _notesController = TextEditingController(text: _initialValues.notes);

  bool get _isGradedCard => widget.stockItem.productCategory == ProductCategory.gradedCard;

  @override
  void dispose() {
    _gradingCompanyController.dispose();
    _gradeController.dispose();
    _certificateNumberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() => widget.onSave(StockItemEditedValues(
        condition: _condition,
        locationId: _locationId,
        notes: _notesController.text,
        gradingCompany: _gradingCompanyController.text,
        grade: _gradeController.text,
        certificateNumber: _certificateNumberController.text,
      ));

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectField<String>(
            label: 'État',
            selection: _condition,
            enabled: !_isGradedCard,
            options: [
              for (final condition in conditionsOfCategory(widget.stockItem.productCategory)) SelectOption(condition.code, condition.label),
            ],
            onChanged: (condition) {
              if (condition != null) setState(() => _condition = condition);
            },
          ),
          if (_isGradedCard) ...[
            const SizedBox(height: 12),
            SuggestionTextField(controller: _gradingCompanyController, label: 'Société de gradation', suggestions: widget.gradingCompanies),
            const SizedBox(height: 12),
            TextField(controller: _gradeController, maxLength: 10, decoration: const InputDecoration(labelText: 'Note')),
            const SizedBox(height: 4),
            TextField(controller: _certificateNumberController, decoration: const InputDecoration(labelText: 'Numéro de certificat')),
          ],
          const SizedBox(height: 12),
          SelectField<String>(
            label: 'Lieu',
            selection: _locationId,
            isClearable: true,
            options: [for (final location in widget.locations) SelectOption(location.id, location.text)],
            onChanged: (locationId) => setState(() => _locationId = locationId),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            minLines: 2,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(labelText: 'Notes', alignLabelWithHint: true),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: widget.isSaving ? null : _save,
              child: widget.isSaving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Enregistrer'),
            ),
          ),
        ],
      );
}
