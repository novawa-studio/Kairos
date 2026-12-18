import 'package:kairos/layers/technical/Formatting/text_format.dart';

enum StockItemStatus {
  inTransit('in-transit', 'en livraison'),
  inStock('in-stock', 'en stock'),
  soldInTransit('sold-in-transit', 'vendu – en livraison'),
  sold('sold', 'vendu');

  const StockItemStatus(this.code, this.label);

  final String code;
  final String label;

  bool get isHeld => this == inTransit || this == inStock;

  static StockItemStatus fromCode(String code) => values.firstWhere((status) => status.code == code, orElse: () => inStock);
}

enum ProductCategory {
  pokemonSealed('pokemon-sealed', 'Pokémon scellé'),
  gradedCard('graded-card', 'Carte gradée'),
  toy('toy', 'Jouet'),
  makeup('makeup', 'Maquillage'),
  other('other', 'Autre');

  const ProductCategory(this.code, this.label);

  final String code;
  final String label;

  static ProductCategory fromCode(String? code) => values.firstWhere((category) => category.code == code, orElse: () => other);
}

enum ConditionCode {
  sealedNew('sealed-new', 'neuf scellé'),
  sealedDamagedBox('sealed-damaged-box', 'neuf boîte abîmée'),
  openedComplete('opened-complete', 'ouvert complet'),
  openedIncomplete('opened-incomplete', 'ouvert incomplet'),
  newWithTags('new-with-tags', 'neuf avec étiquette / emballage'),
  newWithoutTags('new-without-tags', 'neuf sans étiquette'),
  veryGood('very-good', 'très bon état'),
  good('good', 'bon état'),
  satisfactory('satisfactory', 'état satisfaisant'),
  graded('graded', 'gradée');

  const ConditionCode(this.code, this.label);

  final String code;
  final String label;

  static ConditionCode? fromCode(String? code) {
    for (final condition in values) {
      if (condition.code == code) return condition;
    }
    return null;
  }
}

const List<ConditionCode> _generalConditions = [
  ConditionCode.newWithTags,
  ConditionCode.newWithoutTags,
  ConditionCode.veryGood,
  ConditionCode.good,
  ConditionCode.satisfactory,
];

List<ConditionCode> conditionsOfCategory(ProductCategory category) => switch (category) {
      ProductCategory.pokemonSealed => const [
          ConditionCode.sealedNew,
          ConditionCode.sealedDamagedBox,
          ConditionCode.openedComplete,
          ConditionCode.openedIncomplete,
        ],
      ProductCategory.gradedCard => const [ConditionCode.graded],
      _ => _generalConditions,
    };

String conditionLabelOf(String conditionCode) => ConditionCode.fromCode(conditionCode)?.label ?? conditionCode;

const List<String> knownGradingCompanies = ['PSA', 'PCA', 'CGC', 'BGS', 'CCC', 'Collect Grade'];

String _gradingCompanyKeyOf(String companyName) => companyName.replaceAll(RegExp(r'\s+'), '').toLowerCase();

String canonicalCompanyName(String companyName) {
  final wantedKey = _gradingCompanyKeyOf(companyName);
  for (final knownCompany in knownGradingCompanies) {
    if (_gradingCompanyKeyOf(knownCompany) == wantedKey) return knownCompany;
  }
  return companyName.trim().replaceAll(RegExp(r'\s+'), ' ');
}

String describeStockItemCondition(String condition, String? gradingCompany, String? grade) =>
    gradingCompany != null && grade != null ? '$gradingCompany $grade' : conditionLabelOf(condition);

String describeConditionUsed(String usedCondition) => ConditionCode.fromCode(usedCondition)?.label ?? usedCondition;

enum ConditionChipTone { primary, accent, neutral }

ConditionChipTone conditionChipToneOf(ProductCategory category) => switch (category) {
      ProductCategory.pokemonSealed => ConditionChipTone.primary,
      ProductCategory.gradedCard => ConditionChipTone.accent,
      _ => ConditionChipTone.neutral,
    };

int compareFrenchText(String left, String right) {
  final foldedOrder = foldAccentsAndCase(left).compareTo(foldAccentsAndCase(right));
  return foldedOrder != 0 ? foldedOrder : left.compareTo(right);
}

List<T> sortStably<T>(List<T> elements, int Function(T left, T right) compare) {
  final indexedElements = elements.indexed.toList()
    ..sort((left, right) {
      final order = compare(left.$2, right.$2);
      return order != 0 ? order : left.$1.compareTo(right.$1);
    });
  return [for (final (_, element) in indexedElements) element];
}
