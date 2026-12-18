import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_preselection.dart';
import 'package:kairos/layers/functional/Stock/data/stock_list_mode_store.dart';
import 'package:kairos/layers/functional/Stock/data/stock_repository.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_product_groups.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_list_cubit.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_filters_panel.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_location_dialog.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_product_group_card.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_selection_bar.dart';
import 'package:kairos/layers/functional/Stock/presentation/widgets/stock_unit_card.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class StockListScreen extends StatelessWidget {
  const StockListScreen({super.key, this.queryParameters = const {}});

  final Map<String, String> queryParameters;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) {
          final api = context.read<KairosApi>();
          return StockListCubit(
            stockRepository: StockRepository(api),
            locationsRepository: LocationsRepository(api),
            listModeStore: const StockListModeStore(),
            initialFilters: StockListFilters.fromQueryParameters(queryParameters),
          )..start();
        },
        child: const _StockListView(),
      );
}

class _StockListView extends StatelessWidget {
  const _StockListView();

  Future<void> _openStockItem(BuildContext context, String stockItemId) async {
    final cubit = context.read<StockListCubit>();
    await context.push('/stock/$stockItemId');
    if (!cubit.isClosed) await cubit.loadStockItems();
  }

  Future<void> _relocate(BuildContext context, StockListState listState) => showStockLocationDialog(
        context,
        selectedCount: listState.selectedStockItemIds.length,
        locations: listState.locations,
        onRelocate: context.read<StockListCubit>().relocateSelection,
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<StockListCubit, StockListState>(
        builder: (context, listState) {
          final cubit = context.read<StockListCubit>();
          final rows = listState.sortedRows;
          final subtitle = summarizeStockList(rows);
          final priceRefreshInformation = listState.priceRefreshInformation;
          final priceRefreshFailure = listState.priceRefreshFailure;
          final itemsFailureMessage = listState.itemsFailureMessage;
          return Column(
            children: [
              Expanded(
                child: KairosPage(
                  title: 'Stock',
                  onRefresh: cubit.refresh,
                  children: [
                    if (subtitle != null) Text(subtitle, style: const TextStyle(color: KairosColors.secondaryText)),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: listState.isRefreshingPrices ? null : cubit.refreshPrices,
                        icon: listState.isRefreshingPrices
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.price_change_outlined),
                        label: const Text('Relever tout mon stock'),
                      ),
                    ),
                    if (priceRefreshInformation != null) StatusBanner.information(priceRefreshInformation),
                    if (priceRefreshFailure != null) StatusBanner.error(priceRefreshFailure),
                    StockFiltersPanel(listState: listState),
                    _StockToolbar(listState: listState, hasRows: rows.isNotEmpty),
                    if (listState.isLoadingItems) const LinearProgressIndicator(),
                    if (itemsFailureMessage != null)
                      LoadFailure(message: itemsFailureMessage, onRetry: cubit.loadStockItems)
                    else if (rows.isEmpty && !listState.isLoadingItems)
                      const EmptyMessage('Aucun exemplaire en stock.')
                    else if (listState.listMode == StockListMode.byUnit)
                      ..._buildUnitCards(context, listState, rows)
                    else
                      ..._buildGroupCards(context, listState, rows),
                  ],
                ),
              ),
              if (listState.isSelecting)
                StockSelectionBar(
                  selectedCount: listState.selectedStockItemIds.length,
                  canSell: canSellSelection(listState.selectedStockItemIds, rows),
                  onRelocate: () => _relocate(context, listState),
                  onSell: () => context.push(buildSaleCreationPath(listState.selectedStockItemIds)),
                  onFinish: cubit.stopSelecting,
                ),
            ],
          );
        },
      );

  List<Widget> _buildUnitCards(BuildContext context, StockListState listState, List<StockItemListRow> rows) {
    final cubit = context.read<StockListCubit>();
    return [
      for (final row in rows)
        StockUnitCard(
          key: ValueKey(row.id),
          row: row,
          isSelecting: listState.isSelecting,
          isSelected: listState.selectedStockItemIds.contains(row.id),
          onOpen: () => _openStockItem(context, row.id),
          onToggleSelection: () => cubit.toggleStockItem(row.id),
        ),
    ];
  }

  List<Widget> _buildGroupCards(BuildContext context, StockListState listState, List<StockItemListRow> rows) {
    final cubit = context.read<StockListCubit>();
    return [
      for (final group in groupStockRowsByProduct(rows))
        StockProductGroupCard(
          key: ValueKey(group.productId),
          group: group,
          isExpanded: listState.expandedProductIds.contains(group.productId),
          isSelecting: listState.isSelecting,
          selectedStockItemIds: listState.selectedStockItemIds,
          onOpenUnit: (stockItemId) => _openStockItem(context, stockItemId),
          onToggleUnit: cubit.toggleStockItem,
          onToggleGroup: () => cubit.toggleProductGroup(group.unitIds),
          onToggleExpansion: () => cubit.toggleProductExpansion(group.productId),
        ),
    ];
  }
}

class _StockToolbar extends StatelessWidget {
  const _StockToolbar({required this.listState, required this.hasRows});

  final StockListState listState;
  final bool hasRows;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StockListCubit>();
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          label: 'Affichage du stock',
          child: SegmentedButton<StockListMode>(
            showSelectedIcon: false,
            segments: [for (final listMode in StockListMode.values) ButtonSegment(value: listMode, label: Text(listMode.label))],
            selected: {listState.listMode},
            onSelectionChanged: (selectedModes) => cubit.changeListMode(selectedModes.single),
          ),
        ),
        if (!listState.isSelecting)
          TextButton.icon(
            onPressed: hasRows ? cubit.startSelecting : null,
            icon: const Icon(Icons.library_add_check_outlined),
            label: const Text('Sélectionner'),
          ),
      ],
    );
  }
}
