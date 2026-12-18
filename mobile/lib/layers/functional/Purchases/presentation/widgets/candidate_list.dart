import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Products/presentation/widgets/product_thumbnail.dart';
import 'package:kairos/layers/functional/Purchases/domain/product_picking.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class CandidateList extends StatelessWidget {
  const CandidateList({
    super.key,
    required this.candidates,
    required this.onPicked,
    this.pendingBarcode,
    this.isScanResult = false,
  });

  final List<ProductCandidate> candidates;
  final ValueChanged<ProductCandidate> onPicked;
  final String? pendingBarcode;
  final bool isScanResult;

  Widget _trailingOf(ProductCandidate candidate) {
    if (isScanResult) {
      return const Chip(
        avatar: Icon(Icons.add, size: 18, color: KairosColors.onPrimary),
        label: Text('Ajouter', style: TextStyle(color: KairosColors.onPrimary)),
        backgroundColor: KairosColors.primary,
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
      );
    }
    return candidate.isInCatalogue
        ? const Icon(Icons.check_circle, color: KairosColors.primary)
        : const Chip(avatar: Icon(Icons.add, size: 18), label: Text('Créer'), visualDensity: VisualDensity.compact);
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final candidate in candidates)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ProductThumbnail(category: candidate.draft.category, imageUrl: candidate.imageUrl),
              title: Text(candidate.label),
              subtitle: Text(describeCandidateSubtitle(candidate, pendingBarcode)),
              trailing: _trailingOf(candidate),
              onTap: () => onPicked(candidate),
            ),
        ],
      );
}
