import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_list_view.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/functional/Stock/presentation/stock_list_cubit.dart';
import 'package:kairos/layers/technical/Widgets/select_field.dart';

class StockFiltersPanel extends StatefulWidget {
  const StockFiltersPanel({super.key, required this.listState});

  final StockListState listState;

  @override
  State<StockFiltersPanel> createState() => _StockFiltersPanelState();
}

class _StockFiltersPanelState extends State<StockFiltersPanel> {
  late final TextEditingController _searchController = TextEditingController(text: widget.listState.filters.search);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch(StockListCubit cubit) {
    _searchController.clear();
    cubit.changeSearch('');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<StockListCubit>();
    final listState = widget.listState;
    final filters = listState.filters;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder(
          valueListenable: _searchController,
          builder: (context, searchValue, child) => TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: cubit.changeSearch,
            decoration: InputDecoration(
              labelText: 'Rechercher',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchValue.text.isEmpty
                  ? null
                  : IconButton(tooltip: 'Effacer la recherche', icon: const Icon(Icons.close), onPressed: () => _clearSearch(cubit)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final category in <ProductCategory?>[null, ...ProductCategory.values])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category?.label ?? 'Tout'),
                    selected: filters.category == category,
                    onSelected: (_) => cubit.changeCategory(category),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: SelectField<StockItemStatus>(
                label: 'Statut',
                selection: filters.status,
                isClearable: true,
                options: [for (final status in StockItemStatus.values) SelectOption(status, status.label)],
                onChanged: cubit.changeStatus,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SelectField<String>(
                label: 'Lieu',
                selection: filters.locationId,
                isClearable: true,
                prefixIcon: Icons.place_outlined,
                options: [for (final location in listState.locations) SelectOption(location.id, location.text)],
                onChanged: cubit.changeLocation,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SelectField<StockSortKey>(
          label: 'Tri',
          selection: listState.sortKey,
          prefixIcon: Icons.swap_vert,
          options: [for (final sortKey in StockSortKey.values) SelectOption(sortKey, sortKey.label)],
          onChanged: (sortKey) => cubit.changeSortKey(sortKey ?? StockSortKey.recent),
        ),
      ],
    );
  }
}
