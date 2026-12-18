import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

class ProductReference extends Equatable {
  const ProductReference({required this.id, required this.name, required this.category});

  factory ProductReference.fromProductJson(Map<String, dynamic> json) => ProductReference(
        id: json['id'] as String,
        name: json['name'] as String,
        category: ProductCategory.fromCode(json['category'] as String?),
      );

  final String id;
  final String name;
  final ProductCategory category;

  @override
  List<Object> get props => [id, name, category];
}

class ProductDraft extends Equatable {
  const ProductDraft({
    required this.name,
    required this.category,
    this.productType,
    this.seriesName,
    this.language,
    this.imageUrl,
    this.cardmarketProductId,
    this.tcgdexCardId,
    this.ebayQuery,
    this.ebayExcludedKeywords = const [],
  });

  factory ProductDraft.fromJson(Map<String, dynamic> json) => ProductDraft(
        name: json['name'] as String,
        category: ProductCategory.fromCode(json['category'] as String?),
        productType: json['productType'] as String?,
        seriesName: json['seriesName'] as String?,
        language: json['language'] as String?,
        imageUrl: json['imageUrl'] as String?,
        cardmarketProductId: (json['cardmarketProductId'] as num?)?.toInt(),
        tcgdexCardId: json['tcgdexCardId'] as String?,
        ebayQuery: json['ebayQuery'] as String?,
        ebayExcludedKeywords: [...(json['ebayExcludedKeywords'] as List<dynamic>? ?? const []).cast<String>()],
      );

  final String name;
  final ProductCategory category;
  final String? productType;
  final String? seriesName;
  final String? language;
  final String? imageUrl;
  final int? cardmarketProductId;
  final String? tcgdexCardId;
  final String? ebayQuery;
  final List<String> ebayExcludedKeywords;

  Map<String, Object?> toJson() => {
        'name': name,
        'category': category.code,
        'productType': productType,
        'seriesName': seriesName,
        'language': language,
        'imageUrl': imageUrl,
        'cardmarketProductId': cardmarketProductId,
        'tcgdexCardId': tcgdexCardId,
        'ebayQuery': ebayQuery,
        'ebayExcludedKeywords': ebayExcludedKeywords,
      };

  @override
  List<Object?> get props => [
        name, category, productType, seriesName, language, imageUrl, cardmarketProductId, tcgdexCardId, ebayQuery, ebayExcludedKeywords,
      ];
}

enum CandidateOrigin {
  catalogue('catalogue', 'Dans votre catalogue'),
  cardmarket('cardmarket', 'Cardmarket'),
  tcgdex('tcgdex', 'TCGdex'),
  identification('identification', 'Code-barres');

  const CandidateOrigin(this.code, this.groupTitle);

  final String code;
  final String groupTitle;

  static CandidateOrigin fromCode(String? code) => values.firstWhere((origin) => origin.code == code, orElse: () => catalogue);
}

class ProductCandidate extends Equatable {
  const ProductCandidate({required this.origin, required this.label, required this.imageUrl, required this.productId, required this.draft});

  factory ProductCandidate.fromJson(Map<String, dynamic> json) => ProductCandidate(
        origin: CandidateOrigin.fromCode(json['origin'] as String?),
        label: json['label'] as String,
        imageUrl: json['imageUrl'] as String?,
        productId: json['productId'] as String?,
        draft: ProductDraft.fromJson(json['draft'] as Map<String, dynamic>),
      );

  final CandidateOrigin origin;
  final String label;
  final String? imageUrl;
  final String? productId;
  final ProductDraft draft;

  bool get isInCatalogue => productId != null;

  String get candidateKey => '${origin.code}|${productId ?? draft.cardmarketProductId ?? draft.tcgdexCardId ?? label}';

  ProductReference? get catalogueReference {
    final catalogueProductId = productId;
    return catalogueProductId == null ? null : ProductReference(id: catalogueProductId, name: draft.name, category: draft.category);
  }

  @override
  List<Object?> get props => [origin, label, imageUrl, productId, draft];
}

List<ProductCandidate> readProductCandidates(Object? json) =>
    [for (final candidateJson in json as List<dynamic>? ?? const []) ProductCandidate.fromJson(candidateJson as Map<String, dynamic>)];

List<String> readStringList(Object? json) => [...(json as List<dynamic>? ?? const []).cast<String>()];

class CatalogueProduct extends Equatable {
  const CatalogueProduct({
    required this.id,
    required this.name,
    required this.categoryCode,
    required this.productType,
    required this.seriesName,
    required this.language,
    required this.imageUrl,
    required this.cardmarketProductId,
    required this.tcgdexCardId,
    required this.ebayQuery,
    required this.ebayExcludedKeywords,
  });

  factory CatalogueProduct.fromJson(Map<String, dynamic> json) => CatalogueProduct(
        id: json['id'] as String,
        name: json['name'] as String,
        categoryCode: json['category'] as String? ?? ProductCategory.other.code,
        productType: json['productType'] as String?,
        seriesName: json['seriesName'] as String?,
        language: json['language'] as String?,
        imageUrl: json['imageUrl'] as String?,
        cardmarketProductId: (json['cardmarketProductId'] as num?)?.toInt(),
        tcgdexCardId: json['tcgdexCardId'] as String?,
        ebayQuery: json['ebayQuery'] as String?,
        ebayExcludedKeywords: readStringList(json['ebayExcludedKeywords']),
      );

  final String id;
  final String name;
  final String categoryCode;
  final String? productType;
  final String? seriesName;
  final String? language;
  final String? imageUrl;
  final int? cardmarketProductId;
  final String? tcgdexCardId;
  final String? ebayQuery;
  final List<String> ebayExcludedKeywords;

  ProductCategory get category => ProductCategory.fromCode(categoryCode);

  Map<String, Object?> buildEbaySettingsChanges({required String? ebayQuery, required List<String> ebayExcludedKeywords}) => {
        'productType': productType,
        'seriesName': seriesName,
        'language': language,
        'imageUrl': imageUrl,
        'cardmarketProductId': cardmarketProductId,
        'tcgdexCardId': tcgdexCardId,
        'ebayQuery': ebayQuery,
        'ebayExcludedKeywords': ebayExcludedKeywords,
      };

  @override
  List<Object?> get props => [
        id, name, categoryCode, productType, seriesName, language, imageUrl, cardmarketProductId, tcgdexCardId, ebayQuery,
        ebayExcludedKeywords,
      ];
}
