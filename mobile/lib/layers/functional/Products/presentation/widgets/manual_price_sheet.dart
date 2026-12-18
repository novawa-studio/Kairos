import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/manual_price_body.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/presentation/product_cubit.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Widgets/money_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

Future<void> showManualPriceSheet(BuildContext context, ProductCategory category) {
  final productCubit = context.read<ProductCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider.value(value: productCubit, child: ManualPriceForm(category: category)),
  );
}

class ManualPriceForm extends StatefulWidget {
  const ManualPriceForm({super.key, required this.category});

  final ProductCategory category;

  @override
  State<ManualPriceForm> createState() => _ManualPriceFormState();
}

class _ManualPriceFormState extends State<ManualPriceForm> {
  final TextEditingController _gradingCompanyController = TextEditingController();
  final TextEditingController _gradeController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  late String _source = manualPriceSourceOptions.first.code;
  late ConditionCode _condition = conditionsOfCategory(widget.category).first;
  String _observedOn = todayAsParisCalendarDate();
  String? _errorMessage;
  bool _isSaving = false;

  bool get _isGradedCard => widget.category == ProductCategory.gradedCard;

  @override
  void dispose() {
    _gradingCompanyController.dispose();
    _gradeController.dispose();
    _priceController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _chooseObservedOn() async {
    final today = parseCalendarDate(todayAsParisCalendarDate());
    final chosenDate = await showDatePicker(
      context: context,
      initialDate: _observedOn.isEmpty ? today : parseCalendarDate(_observedOn),
      firstDate: DateTime(2000),
      lastDate: today,
      helpText: 'Date',
    );
    if (chosenDate != null && mounted) {
      setState(() => _observedOn = calendarDateOf(chosenDate));
    }
  }

  Future<void> _submit() async {
    final outcome = buildManualPriceBody(
      ManualPriceFormValues(
        source: _source,
        condition: _condition.code,
        isGradedCard: _isGradedCard,
        gradingCompany: _gradingCompanyController.text,
        grade: _gradeController.text,
        priceText: _priceController.text,
        observedOn: _observedOn,
        url: _urlController.text,
      ),
      todayAsParisCalendarDate(),
    );
    switch (outcome) {
      case ManualPriceRefusal(:final message):
        setState(() => _errorMessage = message);
      case ManualPriceBody(:final body):
        setState(() => _isSaving = true);
        final isSaved = await context.read<ProductCubit>().saveManualPrice(body);
        if (!mounted) return;
        if (isSaved) {
          _priceController.clear();
          _urlController.clear();
          Navigator.of(context).pop();
          return;
        }
        setState(() {
          _isSaving = false;
          _errorMessage = 'Le prix n’a pas pu être enregistré.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final conditionOptions = conditionsOfCategory(widget.category);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const Text('Ajouter un prix vu', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              DropdownButtonFormField<String>(
                initialValue: _source,
                decoration: const InputDecoration(labelText: 'Source'),
                items: [for (final sourceOption in manualPriceSourceOptions) DropdownMenuItem(value: sourceOption.code, child: Text(sourceOption.label))],
                onChanged: (source) => setState(() => _source = source ?? _source),
              ),
              DropdownButtonFormField<ConditionCode>(
                initialValue: _condition,
                decoration: const InputDecoration(labelText: 'État'),
                items: [for (final condition in conditionOptions) DropdownMenuItem(value: condition, child: Text(condition.label))],
                onChanged: conditionOptions.length <= 1 ? null : (condition) => setState(() => _condition = condition ?? _condition),
              ),
              if (_isGradedCard) ...[
                TextField(controller: _gradingCompanyController, decoration: const InputDecoration(labelText: 'Société de gradation')),
                TextField(
                  controller: _gradeController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Note'),
                ),
              ],
              MoneyField(controller: _priceController, label: 'Prix vu'),
              InkWell(
                onTap: _chooseObservedOn,
                borderRadius: BorderRadius.circular(10),
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Date', suffixIcon: Icon(Icons.event)),
                  child: Text(_observedOn.isEmpty ? '' : formatCalendarDate(_observedOn)),
                ),
              ),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(labelText: 'Lien (facultatif)'),
              ),
              if (_errorMessage != null) StatusBanner.error(_errorMessage!),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 8,
                children: [
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
                  FilledButton(onPressed: _isSaving ? null : _submit, child: const Text('Enregistrer')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
