import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Products/data/products_repository.dart';
import 'package:kairos/layers/functional/Products/presentation/product_cubit.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/ebay_search_settings_form.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/manual_price_sheet.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/price_by_source_panel.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/price_history_chart.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_header.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_value_figures.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/retained_listings_sheet.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

const String preferredConditionQueryParameter = 'condition';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    final preferredCondition = GoRouterState.of(context).uri.queryParameters[preferredConditionQueryParameter];
    return BlocProvider(
      create: (context) => ProductCubit(ProductsRepository(context.read<KairosApi>()), productId: productId, preferredCondition: preferredCondition)
        ..load(),
      child: const _ProductView(),
    );
  }
}

class _ProductView extends StatelessWidget {
  const _ProductView();

  @override
  Widget build(BuildContext context) => BlocBuilder<ProductCubit, ProductState>(
        builder: (context, productState) {
          final cubit = context.read<ProductCubit>();
          final product = productState.product;
          return switch (productState.loadStatus) {
            ProductLoadStatus.loading => const KairosPage(title: 'Produit', children: [LoadingIndicator()]),
            ProductLoadStatus.notFound => const KairosPage(title: 'Produit', children: [EmptyMessage('Produit introuvable.')]),
            ProductLoadStatus.failed => KairosPage(
                title: 'Produit',
                children: [LoadFailure(message: productState.loadFailureMessage ?? 'Une erreur est survenue.', onRetry: cubit.retryLoad)],
              ),
            ProductLoadStatus.loaded when product == null => const KairosPage(title: 'Produit', children: [LoadingIndicator()]),
            ProductLoadStatus.loaded => KairosPage(
                title: 'Produit',
                onRefresh: cubit.load,
                children: [
                  ProductHeader(
                    product: product!,
                    heldCount: productState.holdingsSummary.heldCount,
                    lastRefreshedAt: productState.overview?.lastRefreshedAt,
                    isRefreshing: productState.isRefreshing,
                    onManualPriceRequested: () => showManualPriceSheet(context, product.category),
                    onRefreshRequested: cubit.refreshPrices,
                  ),
                  if (productState.refreshMessage != null) StatusBanner.information(productState.refreshMessage!),
                  if (productState.errorMessage != null) StatusBanner.error(productState.errorMessage!),
                  ProductValueFigures(
                    selectedColumn: productState.selectedColumn,
                    retainedValueDescription: productState.retainedValueDescription,
                    holdingsSummary: productState.holdingsSummary,
                    gainPerItemCents: productState.gainPerItemCents,
                  ),
                  PriceBySourcePanel(
                    columns: productState.columns,
                    rows: productState.rows,
                    selectedColumnKey: productState.selectedColumnKey,
                    highlightedSnapshotId: productState.highlightedSnapshotId,
                    cardReferences: productState.overview?.cardReferences ?? const [],
                    isRefreshPending: productState.overview?.isRefreshPending ?? false,
                    onColumnSelected: cubit.selectColumn,
                    onCellOpened: (priceCell) => showRetainedListingsSheet(context, priceCell.snapshotId),
                  ),
                  KairosPanel(
                    title: 'Historique${productState.selectedColumn == null ? '' : ' · ${productState.selectedColumn!.label}'}',
                    child: PriceHistoryChart(chartSeries: productState.chartSeries),
                  ),
                  KairosPanel(
                    title: 'Recherche eBay',
                    child: EbaySearchSettingsForm(
                      key: ValueKey(product.id),
                      ebayQuery: product.ebayQuery,
                      excludedKeywords: product.ebayExcludedKeywords,
                      isBusy: productState.isBusy,
                    ),
                  ),
                ],
              ),
          };
        },
      );
}
