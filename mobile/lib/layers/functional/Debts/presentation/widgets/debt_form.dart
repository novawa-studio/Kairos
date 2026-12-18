import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/functional/Debts/presentation/debts_cubit.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Widgets/money_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class DebtForm extends StatefulWidget {
  const DebtForm({super.key});

  @override
  State<DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends State<DebtForm> {
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submitDebt() async {
    final isCreated = await context.read<DebtsCubit>().createDebt(amountText: _amountController.text, reasonText: _reasonController.text);
    if (isCreated && mounted) {
      _amountController.clear();
      _reasonController.clear();
    }
  }

  Future<void> _pickCreatedOn(String createdOn) async {
    final cubit = context.read<DebtsCubit>();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: parseCalendarDate(createdOn),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate != null) {
      cubit.selectCreatedOn(calendarDateOf(pickedDate));
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<DebtsCubit, DebtsState>(
        builder: (context, debtsState) {
          final cubit = context.read<DebtsCubit>();
          return Form(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('debt-person-${debtsState.selectedPersonId}'),
                  initialValue: debtsState.selectedPersonId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Personne'),
                  items: [
                    for (final person in debtsState.persons)
                      DropdownMenuItem(value: person.id, child: Text(person.text, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: cubit.selectPerson,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<DebtDirection>(
                  key: ValueKey('debt-direction-${debtsState.direction.code}'),
                  initialValue: debtsState.direction,
                  decoration: const InputDecoration(labelText: 'Sens'),
                  items: [
                    for (final direction in DebtDirection.values) DropdownMenuItem(value: direction, child: Text(direction.label)),
                  ],
                  onChanged: (direction) => cubit.selectDirection(direction ?? DebtDirection.owedToMe),
                ),
                const SizedBox(height: 12),
                MoneyField(controller: _amountController, label: 'Montant'),
                const SizedBox(height: 12),
                TextField(
                  controller: _reasonController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Motif'),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => _pickCreatedOn(debtsState.createdOn),
                  borderRadius: BorderRadius.circular(8),
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date', suffixIcon: Icon(Icons.calendar_today_outlined)),
                    child: Text(formatCalendarDate(debtsState.createdOn)),
                  ),
                ),
                if (debtsState.formErrorMessage != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner.error(debtsState.formErrorMessage!),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton(onPressed: debtsState.isSubmitting ? null : _submitDebt, child: const Text('Ajouter la dette')),
                    TextButton(onPressed: () => context.push('/personnes'), child: const Text('Créer une personne')),
                  ],
                ),
              ],
            ),
          );
        },
      );
}
