import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

void main() {
  test('canonicalises grading company names', () {
    expect(canonicalCompanyName(' p s a '), 'PSA');
    expect(canonicalCompanyName('collectgrade'), 'Collect Grade');
    expect(canonicalCompanyName('  Ace   Grading '), 'Ace Grading');
  });

  test('describes a stock item condition, graded first', () {
    expect(describeStockItemCondition('graded', 'PSA', '10'), 'PSA 10');
    expect(describeStockItemCondition('graded', 'PSA', null), 'gradée');
    expect(describeStockItemCondition('very-good', null, null), 'très bon état');
    expect(describeConditionUsed('good'), 'bon état');
    expect(describeConditionUsed('PSA 9'), 'PSA 9');
  });

  test('colours the condition chip by product category', () {
    expect(conditionChipToneOf(ProductCategory.pokemonSealed), ConditionChipTone.primary);
    expect(conditionChipToneOf(ProductCategory.gradedCard), ConditionChipTone.accent);
    expect(conditionChipToneOf(ProductCategory.toy), ConditionChipTone.neutral);
  });

  test('orders French text without accents nor case and sorts stably', () {
    expect(['étui', 'Zèbre', 'abri', 'Écrin'].toList()..sort(compareFrenchText), ['abri', 'Écrin', 'étui', 'Zèbre']);
    final sortedPairs = sortStably([('b', 1), ('a', 2), ('b', 3), ('a', 4)], (left, right) => left.$1.compareTo(right.$1));
    expect(sortedPairs, [('a', 2), ('a', 4), ('b', 1), ('b', 3)]);
  });
}
