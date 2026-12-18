import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Settings/domain/condition_rules.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

void main() {
  group('conditionKeptInCategory', () {
    test('keeps a condition allowed in the new category', () {
      expect(conditionKeptInCategory(ProductCategory.toy, ConditionCode.good), ConditionCode.good);
      expect(conditionKeptInCategory(ProductCategory.makeup, ConditionCode.good), ConditionCode.good);
    });

    test('falls back to the first condition of the category', () {
      expect(conditionKeptInCategory(ProductCategory.gradedCard, ConditionCode.sealedNew), ConditionCode.graded);
      expect(conditionKeptInCategory(ProductCategory.toy, ConditionCode.openedIncomplete), ConditionCode.newWithTags);
      expect(conditionKeptInCategory(ProductCategory.pokemonSealed, ConditionCode.graded), ConditionCode.sealedNew);
    });
  });

  group('ConditionMappingsCatalogue.fromJson', () {
    test('reads mappings and title rules', () {
      final catalogue = ConditionMappingsCatalogue.fromJson({
        'mappings': [
          {'category': 'toy', 'source': 'ebay', 'sourceCondition': 'Neuf', 'kairosCondition': 'new-with-tags'},
        ],
        'rules': [
          {'id': 'rule-1', 'category': 'pokemon-sealed', 'keywords': ['abîm*', 'cabossé'], 'kairosCondition': 'sealed-damaged-box', 'priority': 20},
        ],
      });

      expect(catalogue.mappings.single,
          const ConditionMapping(category: ProductCategory.toy, source: 'ebay', sourceCondition: 'Neuf', kairosCondition: ConditionCode.newWithTags));
      expect(
        catalogue.rules.single,
        const TitleConditionRule(
          id: 'rule-1',
          category: ProductCategory.pokemonSealed,
          keywords: ['abîm*', 'cabossé'],
          kairosCondition: ConditionCode.sealedDamagedBox,
          priority: 20,
        ),
      );
    });
  });

  group('payloads', () {
    const mapping = ConditionMapping(category: ProductCategory.toy, source: 'ebay', sourceCondition: 'Neuf', kairosCondition: ConditionCode.good);

    test('sends a mapping and its key with codes', () {
      expect(mapping.toJson(), {'category': 'toy', 'source': 'ebay', 'sourceCondition': 'Neuf', 'kairosCondition': 'good'});
      expect(mapping.keyQuery, {'category': 'toy', 'source': 'ebay', 'sourceCondition': 'Neuf'});
      expect(mapping.withKairosCondition(ConditionCode.veryGood).toJson()['kairosCondition'], 'very-good');
    });

    test('sends a title rule draft with the typed priority', () {
      const draft = TitleRuleDraft(
        category: ProductCategory.pokemonSealed,
        keywords: ['ouvert'],
        kairosCondition: ConditionCode.openedIncomplete,
        priority: 10,
      );

      expect(draft.toJson(), {'category': 'pokemon-sealed', 'keywords': ['ouvert'], 'kairosCondition': 'opened-incomplete', 'priority': 10});
    });

    test('reads the priority as an integer only', () {
      expect(parsePriorityInput(' 15 '), 15);
      expect(parsePriorityInput(''), isNull);
      expect(parsePriorityInput('1.5'), isNull);
    });
  });

  group('keywords', () {
    test('adds a trimmed keyword at the end, without duplicate', () {
      expect(withKeyword(['abîm*'], ' cabossé '), ['abîm*', 'cabossé']);
      expect(withKeyword(['abîm*', 'cabossé'], 'abîm*'), ['cabossé', 'abîm*']);
      expect(withKeyword(['abîm*'], '   '), ['abîm*']);
    });

    test('removes a keyword', () => expect(withoutKeyword(['abîm*', 'cabossé'], 'abîm*'), ['cabossé']));
  });

  group('descriptions', () {
    const rule = TitleConditionRule(
      id: 'rule-1',
      category: ProductCategory.pokemonSealed,
      keywords: ['abîm*', 'cabossé'],
      kairosCondition: ConditionCode.sealedDamagedBox,
      priority: 20,
    );

    test('describes a mapping row', () {
      expect(
        describeConditionMapping(
          const ConditionMapping(category: ProductCategory.gradedCard, source: 'ebay', sourceCondition: 'Gradé', kairosCondition: ConditionCode.graded),
        ),
        'Carte gradée · ebay · Gradé',
      );
    });

    test('describes a title rule row', () {
      expect(describeTitleRule(rule), 'Pokémon scellé · abîm*, cabossé');
      expect(describeTitleRuleOutcome(rule), 'neuf boîte abîmée · priorité 20');
      expect(describeRuleKeywords(rule), 'abîm*, cabossé');
    });
  });
}
