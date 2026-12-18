import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

class CardSetChoice extends Equatable {
  const CardSetChoice({required this.id, required this.name, required this.subtitle});

  factory CardSetChoice.fromCardSetJson(Map<String, dynamic> json) => CardSetChoice(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: pluralizeFrench((json['cardCount'] as num? ?? 0).toInt(), 'carte'),
      );

  factory CardSetChoice.fromSealedSetJson(Map<String, dynamic> json) => CardSetChoice(
        id: json['id'] as String,
        name: json['name'] as String,
        subtitle: pluralizeFrench((json['sealedProductCount'] as num? ?? 0).toInt(), 'produit scellé', 'produits scellés'),
      );

  final String id;
  final String name;
  final String subtitle;

  @override
  List<Object> get props => [id, name, subtitle];
}

bool matchesCardSetName(String cardSetName, String typedText) =>
    foldAccentsAndCase(cardSetName).contains(foldAccentsAndCase(typedText.trim()));

class CatalogueSearchOutcome extends Equatable {
  const CatalogueSearchOutcome({required this.candidates, required this.unavailableSources});

  factory CatalogueSearchOutcome.fromJson(Map<String, dynamic> json) => CatalogueSearchOutcome(
        candidates: readProductCandidates(json['candidates']),
        unavailableSources: readStringList(json['unavailableSources']),
      );

  final List<ProductCandidate> candidates;
  final List<String> unavailableSources;

  @override
  List<Object> get props => [candidates, unavailableSources];
}
