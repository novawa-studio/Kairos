import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/price_table.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

PriceCell priceCellOf({
  required String source,
  required String condition,
  required int figureCents,
  String observedAt = '2026-12-10T10:00:00Z',
  String snapshotId = 'snapshot',
  String? gradingCompany,
  String? grade,
  bool isStale = false,
}) =>
    PriceCell(
      source: source,
      condition: condition,
      gradingCompany: gradingCompany,
      grade: grade,
      figureCents: figureCents,
      listingCount: 3,
      observedAt: observedAt,
      snapshotId: snapshotId,
      isStale: isStale,
      listings: const [],
    );

RetainedValue retainedValueOf(String condition, int? valueCents, {bool approximate = false, String? usedCondition}) => RetainedValue(
      condition: condition,
      gradingCompany: null,
      grade: null,
      valueCents: valueCents,
      approximate: approximate,
      usedCondition: usedCondition,
    );

void main() {
  group('buildPriceColumns', () {
    test('lists the conditions of a non-graded category', () {
      final columns = buildPriceColumns(ProductCategory.pokemonSealed, const []);
      expect([for (final column in columns) column.key], ['sealed-new', 'sealed-damaged-box', 'opened-complete', 'opened-incomplete']);
      expect(columns.first.label, 'neuf scellé');
    });

    test('builds graded columns from the observed cells, sorted by company then best grade', () {
      final columns = buildPriceColumns(ProductCategory.gradedCard, [
        priceCellOf(source: 'ebay', condition: 'graded', figureCents: 100, gradingCompany: 'psa', grade: '9'),
        priceCellOf(source: 'ebay', condition: 'graded', figureCents: 100, gradingCompany: 'PSA', grade: '10'),
        priceCellOf(source: 'ebay', condition: 'graded', figureCents: 100, gradingCompany: 'collect  grade', grade: ' 9.5 '),
      ]);
      expect([for (final column in columns) column.label], ['Collect Grade 9.5', 'PSA 10', 'PSA 9']);
      expect(columns[1].key, 'graded|PSA|10');
    });
  });

  test('keeps the latest observed cell per source and column', () {
    final columns = buildPriceColumns(ProductCategory.pokemonSealed, const []);
    final rows = buildPriceRows([
      priceCellOf(source: 'ebay', condition: 'sealed-new', figureCents: 5000, observedAt: '2026-12-01T10:00:00Z', snapshotId: 'old'),
      priceCellOf(source: 'ebay', condition: 'sealed-new', figureCents: 5200, observedAt: '2026-12-10T10:00:00Z', snapshotId: 'recent'),
    ], columns);
    expect([for (final row in rows) row.source.label], ['eBay', 'Cardmarket', 'Vinted', 'Leboncoin', 'Autre']);
    expect(rows.first.cells.first?.snapshotId, 'recent');
    expect(rows[1].cells.first, isNull);
  });

  test('chooses the preferred condition, then sealed new, then the first column', () {
    final sealedColumns = buildPriceColumns(ProductCategory.pokemonSealed, const []);
    expect(chooseDefaultColumnKey(sealedColumns, 'opened-complete'), 'opened-complete');
    expect(chooseDefaultColumnKey(sealedColumns, 'unknown'), 'sealed-new');
    expect(chooseDefaultColumnKey(buildPriceColumns(ProductCategory.toy, const []), null), 'new-with-tags');
    expect(chooseDefaultColumnKey(const [], null), isNull);
  });

  test('highlights the fresh cell closest to an exact retained value', () {
    final columns = buildPriceColumns(ProductCategory.pokemonSealed, const []);
    final rows = buildPriceRows([
      priceCellOf(source: 'ebay', condition: 'sealed-new', figureCents: 5000, snapshotId: 'ebay-snapshot'),
      priceCellOf(source: 'cardmarket', condition: 'sealed-new', figureCents: 4500, snapshotId: 'cardmarket-snapshot'),
      priceCellOf(source: 'vinted', condition: 'sealed-new', figureCents: 4600, snapshotId: 'stale-snapshot', isStale: true),
    ], columns);
    final retainedValue = findRetainedValue([retainedValueOf('sealed-new', 4600)], columns.first);
    expect(findRetainedCellSnapshotId(rows, 0, retainedValue), 'cardmarket-snapshot');
    expect(findRetainedCellSnapshotId(rows, 0, retainedValueOf('sealed-new', 4600, approximate: true)), isNull);
    expect(findRetainedValue([retainedValueOf('opened-complete', 1)], columns.first), isNull);
  });

  test('describes the retained value', () {
    expect(describeRetainedValue(null).figureText, 'pas de prix');
    expect(describeRetainedValue(retainedValueOf('sealed-new', null)).hasPrice, isFalse);
    final exactDescription = describeRetainedValue(retainedValueOf('sealed-new', 4600));
    expect(exactDescription.figureText, formatEuros(4600));
    expect(exactDescription.approximateTooltip, isNull);
    final approximateDescription =
        describeRetainedValue(retainedValueOf('sealed-damaged-box', 4000, approximate: true, usedCondition: 'sealed-new'));
    expect(approximateDescription.figureText, '≈ ${formatEuros(4000)}');
    expect(approximateDescription.approximateTooltip, 'estimé à partir de l’état neuf scellé');
  });

  test('describes cells, card references and refresh outcomes', () {
    final priceCell = priceCellOf(source: 'ebay', condition: 'sealed-new', figureCents: 5000, isStale: true);
    expect(describePriceCellNote(priceCell), '3 annonces · 10/12/2026 · ancien');
    expect(describePriceCellForAccessibility('eBay', 'neuf scellé', priceCell), 'eBay, neuf scellé : ${formatEuros(5000)}, relevé le 10/12/2026, ancien');
    const cardReference = CardReference(
      source: 'tcgdex',
      averageCents: null,
      trendCents: 1234,
      lowCents: 1000,
      observedAt: '2026-12-10T10:00:00Z',
      snapshotId: 'card-snapshot',
      isStale: false,
    );
    expect(describeCardReference(cardReference), 'TCGdex : ${formatEuros(1234)} (10/12/2026)');
    expect(describeRefreshOutcome(const []), 'Prix relevés.');
    expect(
      describeRefreshOutcome(const [UnavailablePriceSource(source: 'ebay', kind: 'missing-key'), UnavailablePriceSource(source: 'x', kind: 'odd')]),
      'Prix relevés. eBay indisponible : clé manquante ; x indisponible : erreur.',
    );
    expect(describeRefreshRefusal(null), 'Déjà relevé il y a moins de 10 minutes.');
    expect(describeRefreshRefusal(4), 'Déjà relevé il y a moins de 10 minutes : réessayez dans 4 min.');
  });
}
