import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/retained_listings.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

IconData productCategoryIcon(ProductCategory category) => switch (category) {
      ProductCategory.pokemonSealed => Icons.inventory_2_outlined,
      ProductCategory.gradedCard => Icons.style_outlined,
      ProductCategory.toy => Icons.toys_outlined,
      ProductCategory.makeup => Icons.brush_outlined,
      ProductCategory.other => Icons.category_outlined,
    };

const LinearGradient _holographicGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF6FA8DC), Color(0xFFA993F0), Color(0xFFE3A44A), Color(0xFF4CC38A)],
);

class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({super.key, required this.category, this.imageUrl, this.size = 52});

  final ProductCategory category;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final imageSource = safeExternalHref(imageUrl);
    final categoryGlyph = Icon(productCategoryIcon(category), size: (size * 0.46).roundToDouble(), color: KairosColors.secondaryText);
    final hasHolographicBorder = category == ProductCategory.gradedCard;
    final innerRadius = BorderRadius.circular(size / 6);
    final picture = ClipRRect(
      borderRadius: innerRadius,
      child: ColoredBox(
        color: KairosColors.surfaceVariant,
        child: Center(
          child: imageSource == null
              ? categoryGlyph
              : Image.network(
                  imageSource,
                  fit: BoxFit.contain,
                  width: size,
                  height: size,
                  errorBuilder: (context, error, stackTrace) => categoryGlyph,
                ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size / 6 + 2),
            gradient: hasHolographicBorder ? _holographicGradient : null,
            border: hasHolographicBorder ? null : Border.all(color: KairosColors.border),
          ),
          child: Padding(padding: EdgeInsets.all(hasHolographicBorder ? 2 : 1), child: picture),
        ),
      ),
    );
  }
}
