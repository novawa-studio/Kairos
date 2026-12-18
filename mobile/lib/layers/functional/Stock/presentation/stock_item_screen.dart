import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_preselection.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item_detail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_item_cubit.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_item_edit_form.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_tags.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/pending_confirmation_dialog.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class StockItemScreen extends StatelessWidget {
  const StockItemScreen({super.key, required this.stockItemId});

  final String stockItemId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) {
          final api = context.read<KairosApi>();
          return StockItemCubit(
            stockItemId: stockItemId,
            stockRepository: StockRepository(api),
            locationsRepository: LocationsRepository(api),
          )..start();
        },
        child: const _StockItemView(),
      );
}

class _StockItemView extends StatelessWidget {
  const _StockItemView();

  Future<void> _confirmPurchaseCancellation(BuildContext context, StockItem stockItem) async {
    final cubit = context.read<StockItemCubit>();
    final isCancelled = await showPendingConfirmation(
      context,
      title: 'Annuler l’achat ?',
      message: describePurchaseCancellation(stockItem.purchaseStockItemCount ?? 1),
      confirmLabel: 'Annuler l’achat',
      onConfirm: cubit.cancelPurchase,
    );
    if (isCancelled && context.mounted) {
      context.go('/stock');
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<StockItemCubit, StockItemState>(
        builder: (context, itemState) {
          final cubit = context.read<StockItemCubit>();
          final stockItem = itemState.stockItem;
          if (stockItem == null) {
            return KairosPage(
              title: 'Exemplaire',
              children: [itemState.isMissing ? const EmptyMessage('Exemplaire introuvable.') : const LoadingIndicator()],
            );
          }
          final actionFailureMessage = itemState.actionFailureMessage;
          return KairosPage(
            title: 'Exemplaire',
            onRefresh: cubit.refresh,
            children: [
              _StockItemHeader(stockItem: stockItem),
              _StockItemActions(
                stockItem: stockItem,
                isReceiving: itemState.isReceiving,
                onReceive: cubit.markAsReceived,
                onCancelPurchase: () => _confirmPurchaseCancellation(context, stockItem),
              ),
              if (actionFailureMessage != null) StatusBanner.error(actionFailureMessage),
              KairosPanel(title: 'Détails', child: _StockItemDetails(stockItem: stockItem, locationLabel: itemState.locationLabel)),
              KairosPanel(
                title: 'Modifier',
                child: StockItemEditForm(
                  key: ValueKey(itemState.formRevision),
                  stockItem: stockItem,
                  locations: itemState.locations,
                  gradingCompanies: itemState.gradingCompanies,
                  isSaving: itemState.isSaving,
                  onSave: cubit.save,
                ),
              ),
              KairosPanel(title: 'Journal du produit', child: _ProductJournal(stockItem: stockItem, changes: itemState.changes)),
            ],
          );
        },
      );
}

class _StockItemHeader extends StatelessWidget {
  const _StockItemHeader({required this.stockItem});

  final StockItem stockItem;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductThumbnail(category: stockItem.productCategory, imageUrl: stockItem.productImageUrl, size: 88),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    ConditionTag(
                      text: describeStockItemCondition(stockItem.condition, stockItem.gradingCompany, stockItem.grade),
                      tone: conditionChipToneOf(stockItem.productCategory),
                    ),
                    OutlinedTag(stockItem.status.label),
                  ],
                ),
                const SizedBox(height: 8),
                Text(stockItem.productName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Prix d’achat ${formatEuros(stockItem.allocatedPurchaseCents)}', style: const TextStyle(color: KairosColors.secondaryText)),
              ],
            ),
          ),
        ],
      );
}

class _StockItemActions extends StatelessWidget {
  const _StockItemActions({required this.stockItem, required this.isReceiving, required this.onReceive, required this.onCancelPurchase});

  final StockItem stockItem;
  final bool isReceiving;
  final VoidCallback onReceive;
  final VoidCallback onCancelPurchase;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (stockItem.status == StockItemStatus.inStock)
            FilledButton.icon(
              onPressed: () => context.push(buildSaleCreationPath([stockItem.id])),
              icon: const Icon(Icons.sell_outlined),
              label: const Text('Vendre'),
            ),
          if (stockItem.status == StockItemStatus.inTransit)
            FilledButton(
              onPressed: isReceiving ? null : onReceive,
              child: isReceiving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Marquer comme reçu'),
            ),
          OutlinedButton(onPressed: () => context.push(buildProductPricesPath(stockItem)), child: const Text('Voir les prix')),
          if (stockItem.status.isHeld)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: KairosColors.error),
              onPressed: onCancelPurchase,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Annuler l’achat'),
            ),
        ],
      );
}

class _StockItemDetails extends StatelessWidget {
  const _StockItemDetails({required this.stockItem, required this.locationLabel});

  final StockItem stockItem;
  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    final detailLines = [
      ('Statut', stockItem.status.label),
      ('Prix d’achat', formatEuros(stockItem.allocatedPurchaseCents)),
      ('État', conditionLabelOf(stockItem.condition)),
      ('Lieu', locationLabel),
      if (stockItem.productCategory == ProductCategory.gradedCard) ...[
        ('Société de gradation', stockItem.gradingCompany ?? '—'),
        ('Note', stockItem.grade ?? '—'),
        ('Numéro de certificat', stockItem.certificateNumber ?? '—'),
      ],
      ('Reçu le', stockItem.receivedOn ?? '—'),
      ('Référence de suivi', stockItem.purchaseTrackingReference ?? '—'),
      ('Notes', stockItem.notes ?? '—'),
    ];
    return Column(
      children: [
        for (final (index, (label, shownValue)) in detailLines.indexed) ...[
          if (index > 0) const Divider(height: 17),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 150, child: Text(label, style: const TextStyle(color: KairosColors.secondaryText))),
              Expanded(child: SelectableText(shownValue)),
            ],
          ),
        ],
      ],
    );
  }
}

class _ProductJournal extends StatelessWidget {
  const _ProductJournal({required this.stockItem, required this.changes});

  final StockItem stockItem;
  final List<CatalogueChange>? changes;

  @override
  Widget build(BuildContext context) {
    final journalChanges = changes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => context.push(buildProductPricesPath(stockItem)),
            child: const Text('Prix et historique du produit'),
          ),
        ),
        if (journalChanges == null)
          const EmptyMessage('Journal indisponible pour le moment.')
        else if (journalChanges.isEmpty)
          const EmptyMessage('Aucune modification enregistrée.')
        else
          for (final change in journalChanges)
            ListTile(contentPadding: EdgeInsets.zero, dense: true, title: Text(change.title), subtitle: Text(change.subtitle)),
      ],
    );
  }
}
