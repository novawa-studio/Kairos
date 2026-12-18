import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Sales/data/sales_repository.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_preselection.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_stock_groups.dart';
import 'package:kairos/layers/functional/Sales/presentation/new_sale_cubit.dart';
import 'package:kairos/layers/functional/Sales/presentation/widgets/sale_stock_picker.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/calendar_date_field.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/money_field.dart';
import 'package:kairos/layers/technical/Widgets/select_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';
import 'package:kairos/layers/technical/Widgets/suggestion_text_field.dart';

class NewSaleScreen extends StatelessWidget {
  const NewSaleScreen({super.key, this.queryParameters = const {}});

  final Map<String, String> queryParameters;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) {
          final api = context.read<KairosApi>();
          return NewSaleCubit(
            salesRepository: SalesRepository(api),
            stockRepository: StockRepository(api),
            personsRepository: PersonsRepository(api),
            soldOn: todayAsCalendarDate(),
            requestedStockItemIds: queryParameters[salePreselectionQueryParameter],
          )..start();
        },
        child: const _NewSaleView(),
      );
}

class _NewSaleView extends StatefulWidget {
  const _NewSaleView();

  @override
  State<_NewSaleView> createState() => _NewSaleViewState();
}

class _NewSaleViewState extends State<_NewSaleView> {
  final _totalPriceController = TextEditingController();
  final _platformController = TextEditingController();
  final _shippingCostController = TextEditingController();
  final _platformFeesController = TextEditingController();
  final _packagingCostController = TextEditingController();
  final _trackingReferenceController = TextEditingController();

  @override
  void dispose() {
    _totalPriceController.dispose();
    _platformController.dispose();
    _shippingCostController.dispose();
    _platformFeesController.dispose();
    _packagingCostController.dispose();
    _trackingReferenceController.dispose();
    super.dispose();
  }

  void _showSuggestedAmounts(NewSaleState saleState) {
    if (saleState.typedPlatformFeesText == null && _platformFeesController.text != saleState.platformFeesText) {
      _platformFeesController.text = saleState.platformFeesText;
    }
    if (saleState.typedPackagingCostText == null && _packagingCostController.text != saleState.packagingCostText) {
      _packagingCostController.text = saleState.packagingCostText;
    }
  }

  Future<void> _submit(NewSaleCubit cubit) async {
    FocusScope.of(context).unfocus();
    if (await cubit.submit() && mounted) {
      context.go('/ventes');
    }
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<NewSaleCubit, NewSaleState>(
        listenWhen: (previous, current) =>
            previous.platformFeesText != current.platformFeesText || previous.packagingCostText != current.packagingCostText,
        listener: (context, saleState) => _showSuggestedAmounts(saleState),
        builder: (context, saleState) {
          final cubit = context.read<NewSaleCubit>();
          final isEditable = !saleState.isLocked;
          final stockFailureMessage = saleState.stockFailureMessage;
          final selectedStockItemIds = saleState.selectedStockItemIds;
          final saleStockGroups = saleState.saleStockGroups;
          return KairosPage(
            title: 'Nouvelle vente',
            children: [
              if (saleState.isLoadingStock) const LinearProgressIndicator(),
              if (stockFailureMessage != null) StatusBanner.error(stockFailureMessage),
              KairosPanel(
                child: Form(
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SaleStockPicker(
                        pickableGroups: listPickableSaleStockGroups(saleStockGroups, selectedStockItemIds),
                        chosenGroups: listChosenSaleStockGroups(saleStockGroups, selectedStockItemIds),
                        isLocked: saleState.isLocked,
                        onAddUnit: cubit.addUnitOfGroup,
                        onRemoveUnit: cubit.removeUnitOfGroup,
                        onRemoveGroup: cubit.removeGroup,
                      ),
                      const SizedBox(height: 12),
                      MoneyField(
                        controller: _totalPriceController,
                        label: 'Prix total',
                        enabled: isEditable,
                        onChanged: (_) => cubit.changeTotalPrice(_totalPriceController.text),
                      ),
                      const SizedBox(height: 12),
                      SuggestionTextField(
                        controller: _platformController,
                        label: 'Plateforme',
                        suggestions: saleState.platformChoices,
                        enabled: isEditable,
                        onChanged: cubit.changePlatform,
                      ),
                      const SizedBox(height: 12),
                      CalendarDateField(
                        label: 'Date de vente',
                        calendarDate: saleState.soldOn,
                        enabled: isEditable,
                        onChanged: cubit.changeSoldOn,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Pas encore payé'),
                        value: saleState.isNotYetPaid,
                        onChanged: isEditable ? cubit.changeNotYetPaid : null,
                      ),
                      if (saleState.isNotYetPaid) _BuyerSelect(saleState: saleState, isEditable: isEditable),
                      _MoreOptions(
                        saleState: saleState,
                        isEditable: isEditable,
                        shippingCostController: _shippingCostController,
                        platformFeesController: _platformFeesController,
                        packagingCostController: _packagingCostController,
                        trackingReferenceController: _trackingReferenceController,
                      ),
                      const SizedBox(height: 12),
                      _ProfitPreview(saleState: saleState),
                      if (saleState.isLocked) ...[
                        const SizedBox(height: 16),
                        const StatusBanner.information('Vente enregistrée — seule la dette reste à créer.'),
                      ],
                      if (saleState.errorMessage.isNotEmpty) ...[const SizedBox(height: 16), StatusBanner.error(saleState.errorMessage)],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: saleState.isSubmitting ? null : () => _submit(cubit),
                        child: saleState.isSubmitting
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(saleState.isLocked ? 'Réessayer de créer la dette' : 'Enregistrer la vente'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      );
}

class _BuyerSelect extends StatelessWidget {
  const _BuyerSelect({required this.saleState, required this.isEditable});

  final NewSaleState saleState;
  final bool isEditable;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SelectField<String>(
          label: 'Acheteur',
          selection: saleState.buyerPersonId,
          isClearable: true,
          enabled: isEditable,
          options: [for (final person in saleState.persons) SelectOption(person.id, person.text)],
          onChanged: context.read<NewSaleCubit>().changeBuyer,
        ),
      );
}

class _MoreOptions extends StatelessWidget {
  const _MoreOptions({
    required this.saleState,
    required this.isEditable,
    required this.shippingCostController,
    required this.platformFeesController,
    required this.packagingCostController,
    required this.trackingReferenceController,
  });

  final NewSaleState saleState;
  final bool isEditable;
  final TextEditingController shippingCostController;
  final TextEditingController platformFeesController;
  final TextEditingController packagingCostController;
  final TextEditingController trackingReferenceController;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NewSaleCubit>();
    final saleExtrasSummary = saleState.saleExtrasSummary;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        maintainState: true,
        title: const Text('Plus d’options'),
        subtitle: saleExtrasSummary.isEmpty ? null : Text(saleExtrasSummary, style: const TextStyle(color: KairosColors.secondaryText)),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Port inclus'),
            value: saleState.isShippingIncluded,
            onChanged: isEditable ? cubit.changeShippingIncluded : null,
          ),
          MoneyField(
            controller: shippingCostController,
            label: 'Frais de port',
            enabled: isEditable,
            onChanged: (_) => cubit.changeShippingCost(shippingCostController.text),
          ),
          const SizedBox(height: 12),
          MoneyField(
            controller: platformFeesController,
            label: 'Frais de plateforme',
            enabled: isEditable,
            onChanged: (_) => cubit.changePlatformFees(platformFeesController.text),
          ),
          const SizedBox(height: 12),
          MoneyField(
            controller: packagingCostController,
            label: 'Emballage',
            enabled: isEditable,
            onChanged: (_) => cubit.changePackagingCost(packagingCostController.text),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: trackingReferenceController,
            enabled: isEditable,
            onChanged: cubit.changeTrackingReference,
            decoration: const InputDecoration(labelText: 'Référence de suivi'),
          ),
          if (!saleState.isNotYetPaid) ...[const SizedBox(height: 12), _BuyerSelect(saleState: saleState, isEditable: isEditable)],
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: () => context.push('/personnes'), child: const Text('Gérer les personnes')),
          ),
        ],
      ),
    );
  }
}

class _ProfitPreview extends StatelessWidget {
  const _ProfitPreview({required this.saleState});

  final NewSaleState saleState;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: KairosColors.surfaceVariant, borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Net de la vente : ${formatEuros(saleState.saleNetCents)}', style: kairosFigureStyle),
            const SizedBox(height: 2),
            Text('Coût d’achat : ${formatEuros(saleState.purchaseCostCents)}', style: kairosFigureStyle),
            const SizedBox(height: 4),
            Text(
              'Bénéfice net : ${formatEuros(saleState.netProfitCents)}',
              style: kairosFigureStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
}
