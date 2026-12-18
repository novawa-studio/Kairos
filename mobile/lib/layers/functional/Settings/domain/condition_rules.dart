import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

const String titleRulesHelpText = 'Un mot-clé reconnaît un mot entier du titre, sans tenir compte des majuscules ni des accents. '
    'Terminez-le par * pour reconnaître tous les mots qui commencent ainsi : abîm* trouve « abîmée ». '
    'Un mot-clé précédé de non, jamais, pas, never ou not est ignoré : « jamais ouvert » ne compte pas comme ouvert.';

ConditionCode conditionKeptInCategory(ProductCategory category, ConditionCode condition) {
  final allowedConditions = conditionsOfCategory(category);
  return allowedConditions.contains(condition) ? condition : allowedConditions.first;
}

ConditionCode _conditionOfJson(Object? conditionCode, ProductCategory category) =>
    ConditionCode.fromCode(conditionCode as String?) ?? conditionsOfCategory(category).first;

class ConditionMapping extends Equatable {
  const ConditionMapping({required this.category, required this.source, required this.sourceCondition, required this.kairosCondition});

  factory ConditionMapping.fromJson(Map<String, dynamic> json) {
    final category = ProductCategory.fromCode(json['category'] as String?);
    return ConditionMapping(
      category: category,
      source: json['source'] as String,
      sourceCondition: json['sourceCondition'] as String,
      kairosCondition: _conditionOfJson(json['kairosCondition'], category),
    );
  }

  final ProductCategory category;
  final String source;
  final String sourceCondition;
  final ConditionCode kairosCondition;

  ConditionMapping withKairosCondition(ConditionCode condition) =>
      ConditionMapping(category: category, source: source, sourceCondition: sourceCondition, kairosCondition: condition);

  Map<String, Object> toJson() => {
        'category': category.code,
        'source': source,
        'sourceCondition': sourceCondition,
        'kairosCondition': kairosCondition.code,
      };

  Map<String, Object> get keyQuery => {'category': category.code, 'source': source, 'sourceCondition': sourceCondition};

  @override
  List<Object> get props => [category, source, sourceCondition, kairosCondition];
}

class TitleConditionRule extends Equatable {
  const TitleConditionRule({
    required this.id,
    required this.category,
    required this.keywords,
    required this.kairosCondition,
    required this.priority,
  });

  factory TitleConditionRule.fromJson(Map<String, dynamic> json) {
    final category = ProductCategory.fromCode(json['category'] as String?);
    return TitleConditionRule(
      id: json['id'] as String,
      category: category,
      keywords: (json['keywords'] as List<dynamic>).map((keyword) => keyword as String).toList(),
      kairosCondition: _conditionOfJson(json['kairosCondition'], category),
      priority: (json['priority'] as num).toInt(),
    );
  }

  final String id;
  final ProductCategory category;
  final List<String> keywords;
  final ConditionCode kairosCondition;
  final int priority;

  @override
  List<Object> get props => [id, category, keywords, kairosCondition, priority];
}

class TitleRuleDraft extends Equatable {
  const TitleRuleDraft({required this.category, required this.keywords, required this.kairosCondition, required this.priority});

  final ProductCategory category;
  final List<String> keywords;
  final ConditionCode kairosCondition;
  final int? priority;

  Map<String, Object?> toJson() => {
        'category': category.code,
        'keywords': keywords,
        'kairosCondition': kairosCondition.code,
        'priority': priority,
      };

  @override
  List<Object?> get props => [category, keywords, kairosCondition, priority];
}

class ConditionMappingsCatalogue extends Equatable {
  const ConditionMappingsCatalogue({required this.mappings, required this.rules});

  factory ConditionMappingsCatalogue.fromJson(Map<String, dynamic> json) => ConditionMappingsCatalogue(
        mappings: (json['mappings'] as List<dynamic>? ?? const [])
            .map((mappingJson) => ConditionMapping.fromJson(mappingJson as Map<String, dynamic>))
            .toList(),
        rules: (json['rules'] as List<dynamic>? ?? const [])
            .map((ruleJson) => TitleConditionRule.fromJson(ruleJson as Map<String, dynamic>))
            .toList(),
      );

  final List<ConditionMapping> mappings;
  final List<TitleConditionRule> rules;

  @override
  List<Object> get props => [mappings, rules];
}

List<String> withKeyword(List<String> keywords, String typedKeyword) {
  final keyword = typedKeyword.trim();
  if (keyword.isEmpty) {
    return keywords;
  }
  return [...keywords.where((existingKeyword) => existingKeyword != keyword), keyword];
}

List<String> withoutKeyword(List<String> keywords, String removedKeyword) =>
    keywords.where((existingKeyword) => existingKeyword != removedKeyword).toList();

int? parsePriorityInput(String typedPriority) => int.tryParse(typedPriority.trim());

String describeConditionMapping(ConditionMapping mapping) => '${mapping.category.label} · ${mapping.source} · ${mapping.sourceCondition}';

String describeRuleKeywords(TitleConditionRule rule) => rule.keywords.join(', ');

String describeTitleRule(TitleConditionRule rule) => '${rule.category.label} · ${describeRuleKeywords(rule)}';

String describeTitleRuleOutcome(TitleConditionRule rule) => '${rule.kairosCondition.label} · priorité ${rule.priority}';
