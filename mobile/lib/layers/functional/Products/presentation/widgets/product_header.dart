import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

Color? _categoryChipColor(ProductCategory category) => switch (category) {
      ProductCategory.pokemonSealed => KairosColors.primary,
      ProductCategory.gradedCard => KairosColors.accent,
      _ => null,
    };

class ProductHeader extends StatelessWidget {
  const ProductHeader({
    super.key,
    required this.product,
    required this.heldCount,
    required this.lastRefreshedAt,
    required this.isRefreshing,
    required this.onManualPriceRequested,
    required this.onRefreshRequested,
  });

  final CatalogueProduct product;
  final int heldCount;
  final String? lastRefreshedAt;
  final bool isRefreshing;
  final VoidCallback onManualPriceRequested;
  final VoidCallback onRefreshRequested;

  @override
  Widget build(BuildContext context) {
    final category = product.category;
    final chipColor = _categoryChipColor(category);
    final refreshedAt = lastRefreshedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            ProductThumbnail(category: category, imageUrl: product.imageUrl, size: 64),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Chip(
                        label: Text(category.label, style: chipColor == null ? null : TextStyle(color: chipColor)),
                        side: chipColor == null ? null : BorderSide(color: chipColor.withValues(alpha: 0.6)),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (heldCount > 0)
                        Chip(label: Text('${pluralizeFrench(heldCount, 'exemplaire')} en stock'), visualDensity: VisualDensity.compact),
                    ],
                  ),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Dernier relevé : ${refreshedAt == null ? 'jamais' : formatParisDateTime(refreshedAt)}',
                    style: const TextStyle(color: KairosColors.secondaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onManualPriceRequested,
                icon: const Icon(Icons.edit_note),
                label: const Text('Ajouter un prix vu'),
              ),
            ),
            Expanded(
              child: FilledButton.icon(
                onPressed: isRefreshing ? null : onRefreshRequested,
                icon: isRefreshing
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
                label: const Text('Relever maintenant'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
