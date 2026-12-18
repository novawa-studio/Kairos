import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/bound_fields.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/purchase_line_card.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class PurchaseFormPanel extends StatelessWidget {
  const PurchaseFormPanel({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<PurchaseFormCubit, PurchaseFormState>(
        builder: (context, formState) => KairosPanel(
          title: 'Achat en cours',
          trailing: formState.draft.lines.isEmpty
              ? null
              : Chip(label: Text(pluralizeFrench(formState.draft.unitCount, 'article')), visualDensity: VisualDensity.compact),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (formState.isPurchaseConfirmed) const _PurchaseConfirmation(),
              if (formState.draft.lines.isEmpty)
                const Text('Choisissez un produit pour commencer l’achat.', style: TextStyle(color: KairosColors.secondaryText))
              else
                _PurchaseFormFields(formState: formState),
            ],
          ),
        ),
      );
}

class _PurchaseConfirmation extends StatelessWidget {
  const _PurchaseConfirmation();

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          decoration: BoxDecoration(
            color: KairosColors.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: KairosColors.success.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: KairosColors.success, size: 20),
              const SizedBox(width: 10),
              const Text('Achat enregistré'),
              TextButton(onPressed: () => context.go('/stock'), child: const Text('Voir le stock')),
              const Spacer(),
              IconButton(
                tooltip: 'Fermer',
                icon: const Icon(Icons.close, size: 20),
                onPressed: context.read<PurchaseFormCubit>().dismissConfirmation,
              ),
            ],
          ),
        ),
      );
}

class _PurchaseFormFields extends StatelessWidget {
  const _PurchaseFormFields({required this.formState});

  final PurchaseFormState formState;

  Future<void> _choosePurchaseDate(BuildContext context) async {
    final cubit = context.read<PurchaseFormCubit>();
    final chosenDate = await showDatePicker(
      context: context,
      initialDate: parseCalendarDate(formState.draft.purchasedOn),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Date d’achat',
    );
    if (chosenDate != null) {
      cubit.changePurchasedOn(calendarDateOf(chosenDate));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PurchaseFormCubit>();
    final draft = formState.draft;
    final isLocked = formState.isLocked;
    return Form(
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final line in draft.lines) PurchaseLineCard(key: ValueKey(line.lineKey), line: line, formState: formState),
          InkWell(
            onTap: isLocked ? null : () => _choosePurchaseDate(context),
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: const InputDecoration(labelText: 'Date d’achat', suffixIcon: Icon(Icons.event)),
              child: Text(formatCalendarDate(draft.purchasedOn)),
            ),
          ),
          if (draft.isPricedPerLine)
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Prix total du lot', helperText: 'Somme des prix par ligne'),
              child: Text(formState.linesTotalText),
            )
          else
            BoundMoneyField(text: draft.totalPriceText, label: 'Prix total du lot', enabled: !isLocked, onChanged: cubit.changeTotalPriceText),
          ClearableDropdownField(
            label: 'Lieu',
            rows: formState.locations,
            selectedRowId: draft.purchaseLocationId,
            enabled: !isLocked,
            onChanged: cubit.changePurchaseLocation,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Prix par ligne'),
            value: draft.isPricedPerLine,
            onChanged: isLocked ? null : cubit.changePricedPerLine,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('En livraison'),
            value: draft.isInTransit,
            onChanged: isLocked ? null : cubit.changeInTransit,
          ),
          if (draft.isInTransit)
            BoundTextField(
              text: draft.trackingReference,
              label: 'Référence de suivi',
              enabled: !isLocked,
              onChanged: cubit.changeTrackingReference,
            ),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
              title: const Text('Plus d’options'),
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 4),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BoundTextField(text: draft.sellerLabel, label: 'Vendeur', enabled: !isLocked, onChanged: cubit.changeSellerLabel),
                const SizedBox(height: 12),
                BoundMoneyField(text: draft.feesText, label: 'Frais', enabled: !isLocked, onChanged: cubit.changeFeesText),
                const SizedBox(height: 12),
                ClearableDropdownField(
                  label: 'Avancé par',
                  rows: formState.persons,
                  selectedRowId: draft.advancedByPersonId,
                  enabled: !isLocked,
                  onChanged: cubit.changeAdvancedByPerson,
                ),
                if (draft.advancedByPersonId != null) ...[
                  const SizedBox(height: 12),
                  BoundMoneyField(
                    text: draft.advancedAmountText,
                    label: 'Montant avancé',
                    enabled: !isLocked,
                    onChanged: cubit.changeAdvancedAmountText,
                  ),
                ],
              ],
            ),
            ),
          ),
          if (isLocked) const StatusBanner.information('Achat enregistré — seule la dette reste à créer.'),
          if (formState.errorMessage != null) StatusBanner.error(formState.errorMessage!),
          FilledButton(
            onPressed: formState.isSubmitting ? null : () => _submit(context),
            child: formState.isSubmitting
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(isLocked ? 'Réessayer de créer la dette' : 'Enregistrer l’achat'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    FocusScope.of(context).unfocus();
    await context.read<PurchaseFormCubit>().submit();
  }
}
