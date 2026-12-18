import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/data/catalogue_repository.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Purchases/domain/product_picking.dart';
import 'package:kairos/layers/functional/Purchases/presentation/product_picker_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/candidate_list.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

const TextStyle _groupLabelStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: KairosColors.secondaryText);

class ProductCandidatePicker extends StatelessWidget {
  const ProductCandidatePicker({super.key, this.identifiedCandidates = const [], this.pendingBarcode, required this.onPicked});

  final List<ProductCandidate> identifiedCandidates;
  final String? pendingBarcode;
  final ValueChanged<ProductReference> onPicked;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => ProductPickerCubit(context.read<CatalogueRepository>()),
        child: _ProductPickerView(identifiedCandidates: identifiedCandidates, pendingBarcode: pendingBarcode, onPicked: onPicked),
      );
}

class _ProductPickerView extends StatelessWidget {
  const _ProductPickerView({required this.identifiedCandidates, required this.pendingBarcode, required this.onPicked});

  final List<ProductCandidate> identifiedCandidates;
  final String? pendingBarcode;
  final ValueChanged<ProductReference> onPicked;

  Future<void> _pickCandidate(BuildContext context, ProductCandidate candidate) async {
    final pickedProduct = await context.read<ProductPickerCubit>().pickCandidate(candidate);
    if (pickedProduct != null) {
      onPicked(pickedProduct);
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ProductPickerCubit, ProductPickerState>(
        builder: (context, pickerState) {
          final cubit = context.read<ProductPickerCubit>();
          final productCategory = pickerState.choices.productCategory;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (identifiedCandidates.isNotEmpty) ...[
                const Text('Résultats du scan', style: _groupLabelStyle),
                CandidateList(
                  candidates: identifiedCandidates,
                  pendingBarcode: pendingBarcode,
                  isScanResult: true,
                  onPicked: (candidate) => _pickCandidate(context, candidate),
                ),
              ],
              if (productCategory == null || pickerState.step == ProductPickingStep.category)
                _CategoryStep(onChosen: cubit.chooseCategory)
              else ...[
                _PickingStepSummary(
                  label: 'Type',
                  value: productCategory.label,
                  icon: productCategoryIcon(productCategory),
                  onChange: cubit.reopenCategoryStep,
                ),
                if (pickerState.step == ProductPickingStep.cardSet)
                  _CardSetStep(pickerState: pickerState)
                else ...[
                  if (categoryUsesCardSets(productCategory))
                    _PickingStepSummary(
                      label: 'Extension',
                      value: pickerState.chosenCardSetLabel,
                      icon: Icons.style_outlined,
                      onChange: cubit.reopenCardSetStep,
                    ),
                  _ArticleStep(
                    pickerState: pickerState,
                    pendingBarcode: pendingBarcode,
                    onCandidatePicked: (candidate) => _pickCandidate(context, candidate),
                    onPicked: onPicked,
                  ),
                ],
              ],
            ],
          );
        },
      );
}

class _CategoryStep extends StatelessWidget {
  const _CategoryStep({required this.onChosen});

  final ValueChanged<ProductCategory> onChosen;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text('Type de produit', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, mainAxisExtent: 88),
            children: [
              for (final productCategory in ProductCategory.values)
                FilledButton.tonal(
                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () => onChosen(productCategory),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 6,
                    children: [
                      Icon(productCategoryIcon(productCategory)),
                      Text(productCategory.label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
            ],
          ),
        ],
      );
}

class _PickingStepSummary extends StatelessWidget {
  const _PickingStepSummary({required this.label, required this.value, required this.icon, required this.onChange});

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: BoxDecoration(color: KairosColors.surfaceVariant, borderRadius: BorderRadius.circular(10)),
        child: Row(
          spacing: 10,
          children: [
            Icon(icon, color: KairosColors.secondaryText, size: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: _groupLabelStyle),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Semantics(
              label: 'Changer : $label',
              button: true,
              excludeSemantics: true,
              child: TextButton(onPressed: onChange, child: const Text('Changer')),
            ),
          ],
        ),
      );
}

class _CardSetStep extends StatefulWidget {
  const _CardSetStep({required this.pickerState});

  final ProductPickerState pickerState;

  @override
  State<_CardSetStep> createState() => _CardSetStepState();
}

class _CardSetStepState extends State<_CardSetStep> {
  late final TextEditingController _filterController = TextEditingController(text: widget.pickerState.cardSetFilterText);

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  void _clearFilter() {
    _filterController.clear();
    context.read<ProductPickerCubit>().changeCardSetFilter('');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPickerCubit>();
    final pickerState = widget.pickerState;
    final filteredChoices = pickerState.filteredCardSetChoices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Text('Extension', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        TextField(
          controller: _filterController,
          decoration: InputDecoration(
            labelText: 'Filtrer les extensions',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: pickerState.cardSetFilterText.isEmpty
                ? null
                : IconButton(tooltip: 'Effacer le filtre', icon: const Icon(Icons.clear), onPressed: _clearFilter),
          ),
          onChanged: cubit.changeCardSetFilter,
        ),
        if (pickerState.isLoadingCardSets) const LinearProgressIndicator(),
        if (pickerState.haveCardSetsFailed) const StatusBanner.error('Extensions indisponibles'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.search),
          title: const Text('Sans extension'),
          subtitle: const Text('Chercher dans tout le catalogue'),
          onTap: cubit.skipCardSet,
        ),
        for (final cardSetChoice in filteredChoices)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.style_outlined),
            title: Text(cardSetChoice.name),
            subtitle: Text(cardSetChoice.subtitle),
            onTap: () => cubit.chooseCardSet(cardSetChoice.id),
          ),
        if (!pickerState.isLoadingCardSets && !pickerState.haveCardSetsFailed && filteredChoices.isEmpty)
          const ListTile(contentPadding: EdgeInsets.zero, enabled: false, title: Text('Aucune extension')),
      ],
    );
  }
}

class _ArticleStep extends StatefulWidget {
  const _ArticleStep({required this.pickerState, required this.pendingBarcode, required this.onCandidatePicked, required this.onPicked});

  final ProductPickerState pickerState;
  final String? pendingBarcode;
  final ValueChanged<ProductCandidate> onCandidatePicked;
  final ValueChanged<ProductReference> onPicked;

  @override
  State<_ArticleStep> createState() => _ArticleStepState();
}

class _ArticleStepState extends State<_ArticleStep> {
  late final TextEditingController _searchController = TextEditingController(text: widget.pickerState.searchText);
  final TextEditingController _newProductNameController = TextEditingController();

  @override
  void didUpdateWidget(covariant _ArticleStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pickerState.searchText != _searchController.text) {
      _searchController.text = widget.pickerState.searchText;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newProductNameController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<ProductPickerCubit>().changeSearchText('');
  }

  Future<void> _createBlankProduct() async {
    final createdProduct = await context.read<ProductPickerCubit>().createBlankProduct(_newProductNameController.text);
    if (createdProduct != null) {
      _newProductNameController.clear();
      widget.onPicked(createdProduct);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductPickerCubit>();
    final pickerState = widget.pickerState;
    final productCategory = pickerState.choices.productCategory;
    final sealedProductKindOptions = pickerState.sealedProductKindOptions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _searchController,
          autofocus: pickerState.choices.cardSetId == null,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: pickerState.searchFieldLabel,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: pickerState.isSearching
                ? const Padding(padding: EdgeInsets.all(14), child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                : pickerState.searchText.isEmpty
                    ? null
                    : IconButton(tooltip: 'Effacer la recherche', icon: const Icon(Icons.clear), onPressed: _clearSearch),
          ),
          onChanged: cubit.changeSearchText,
        ),
        if (sealedProductKindOptions.length > 1)
          Semantics(
            label: 'Type de produit scellé',
            container: true,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final sealedProductKind in sealedProductKindOptions)
                  ChoiceChip(
                    label: Text(sealedProductKind),
                    selected: pickerState.sealedProductKind == sealedProductKind,
                    onSelected: (isSelected) => cubit.chooseSealedProductKind(isSelected ? sealedProductKind : null),
                  ),
              ],
            ),
          ),
        if (pickerState.hasSearchFailed) const StatusBanner.error('La recherche a échoué. Réessayez.'),
        for (final unavailableMessage in pickerState.unavailableMessages)
          Text(unavailableMessage, style: const TextStyle(color: KairosColors.secondaryText)),
        if (pickerState.hasNoResult)
          const Text('Aucun article trouvé : créez-le ci-dessous.', style: TextStyle(color: KairosColors.secondaryText)),
        for (final candidateGroup in pickerState.candidateGroups)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(candidateGroup.title, style: _groupLabelStyle),
              CandidateList(candidates: candidateGroup.candidates, pendingBarcode: widget.pendingBarcode, onPicked: widget.onCandidatePicked),
            ],
          ),
        if (pickerState.hasCreationFailed) const StatusBanner.error('Impossible de créer ce produit.'),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: TextField(
                controller: _newProductNameController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: 'Nouveau produit · ${productCategory?.label ?? ''}'),
                onSubmitted: (_) => _createBlankProduct(),
              ),
            ),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: pickerState.isCreating ? null : _createBlankProduct,
                child: pickerState.isCreating
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Créer'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
