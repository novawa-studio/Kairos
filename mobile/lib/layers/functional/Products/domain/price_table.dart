import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

const String _gradedConditionCode = 'graded';
const String _fallbackConditionCode = 'sealed-new';

class PriceSourceRow {
  const PriceSourceRow({required this.source, required this.label, required this.color});

  final String source;
  final String label;
  final Color color;
}

const List<PriceSourceRow> priceSourceRows = [
  PriceSourceRow(source: 'ebay', label: 'eBay', color: Color(0xFF6FA8DC)),
  PriceSourceRow(source: 'cardmarket', label: 'Cardmarket', color: Color(0xFF4CC38A)),
  PriceSourceRow(source: 'vinted', label: 'Vinted', color: Color(0xFFA993F0)),
  PriceSourceRow(source: 'leboncoin', label: 'Leboncoin', color: Color(0xFFE3A44A)),
  PriceSourceRow(source: 'other', label: 'Autre', color: Color(0xFF5FD1C1)),
];

const Map<String, String> cardReferenceSourceLabels = {'tcgdex': 'TCGdex'};

String _gradingComparisonKeyOf(String companyName) => companyName.replaceAll(RegExp(r'\s+'), '').toLowerCase();

String _collapseSpaces(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

String canonicalCompanyName(String companyName) {
  final comparisonKey = _gradingComparisonKeyOf(companyName);
  for (final knownCompany in knownGradingCompanies) {
    if (_gradingComparisonKeyOf(knownCompany) == comparisonKey) {
      return knownCompany;
    }
  }
  return _collapseSpaces(companyName);
}

String gradedColumnKey(String gradingCompany, String grade) =>
    '$_gradedConditionCode|${canonicalCompanyName(gradingCompany).toUpperCase()}|${_collapseSpaces(grade)}';

String columnKeyOf(PricedCondition pricedCondition) => pricedCondition.condition == _gradedConditionCode
    ? gradedColumnKey(pricedCondition.gradingCompany ?? '', pricedCondition.grade ?? '')
    : pricedCondition.condition;

class PriceColumn extends Equatable {
  const PriceColumn({required this.key, required this.label, required this.condition, required this.gradingCompany, required this.grade});

  final String key;
  final String label;
  final String condition;
  final String? gradingCompany;
  final String? grade;

  @override
  List<Object?> get props => [key, label, condition, gradingCompany, grade];
}

int _compareGradedColumns(PriceColumn left, PriceColumn right) {
  final companyOrder = foldAccentsAndCase(left.gradingCompany ?? '').compareTo(foldAccentsAndCase(right.gradingCompany ?? ''));
  if (companyOrder != 0) {
    return companyOrder;
  }
  final leftGrade = double.tryParse(left.grade ?? '');
  final rightGrade = double.tryParse(right.grade ?? '');
  return leftGrade == null || rightGrade == null ? 0 : rightGrade.compareTo(leftGrade);
}

List<PriceColumn> buildPriceColumns(ProductCategory category, List<PriceCell> cells) {
  if (category != ProductCategory.gradedCard) {
    return [
      for (final condition in conditionsOfCategory(category))
        PriceColumn(key: condition.code, label: condition.label, condition: condition.code, gradingCompany: null, grade: null),
    ];
  }
  final columnsByKey = <String, PriceColumn>{};
  for (final priceCell in cells) {
    final cellCompany = priceCell.gradingCompany;
    final cellGrade = priceCell.grade;
    if (priceCell.condition == _gradedConditionCode && cellCompany != null && cellGrade != null) {
      final gradingCompany = canonicalCompanyName(cellCompany);
      final grade = _collapseSpaces(cellGrade);
      final columnKey = columnKeyOf(priceCell);
      columnsByKey[columnKey] = PriceColumn(
        key: columnKey,
        label: '$gradingCompany $grade',
        condition: _gradedConditionCode,
        gradingCompany: gradingCompany,
        grade: grade,
      );
    }
  }
  return columnsByKey.values.toList()..sort(_compareGradedColumns);
}

class PriceRow extends Equatable {
  const PriceRow({required this.source, required this.cells});

  final PriceSourceRow source;
  final List<PriceCell?> cells;

  @override
  List<Object?> get props => [source.source, cells];
}

PriceCell? _latestObservedCell(Iterable<PriceCell> cells) {
  PriceCell? latestCell;
  for (final candidateCell in cells) {
    if (latestCell == null || DateTime.parse(candidateCell.observedAt).isAfter(DateTime.parse(latestCell.observedAt))) {
      latestCell = candidateCell;
    }
  }
  return latestCell;
}

List<PriceRow> buildPriceRows(List<PriceCell> cells, List<PriceColumn> columns) => [
      for (final sourceRow in priceSourceRows)
        PriceRow(
          source: sourceRow,
          cells: [
            for (final column in columns)
              _latestObservedCell(cells.where((priceCell) => priceCell.source == sourceRow.source && columnKeyOf(priceCell) == column.key)),
          ],
        ),
    ];

String? chooseDefaultColumnKey(List<PriceColumn> columns, String? preferredCondition) {
  for (final column in columns) {
    if (column.key == preferredCondition) {
      return column.key;
    }
  }
  for (final column in columns) {
    if (column.key == _fallbackConditionCode) {
      return column.key;
    }
  }
  return columns.isEmpty ? null : columns.first.key;
}

RetainedValue? findRetainedValue(List<RetainedValue> retainedValues, PriceColumn? column) {
  if (column == null) {
    return null;
  }
  for (final retainedValue in retainedValues) {
    if (columnKeyOf(retainedValue) == column.key) {
      return retainedValue;
    }
  }
  return null;
}

String? findRetainedCellSnapshotId(List<PriceRow> rows, int columnIndex, RetainedValue? retainedValue) {
  final retainedCents = retainedValue?.valueCents;
  if (retainedValue == null || retainedCents == null || retainedValue.approximate || columnIndex < 0) {
    return null;
  }
  PriceCell? closestCell;
  for (final row in rows) {
    final priceCell = columnIndex < row.cells.length ? row.cells[columnIndex] : null;
    if (priceCell == null || priceCell.isStale) {
      continue;
    }
    if (closestCell == null || (priceCell.figureCents - retainedCents).abs() < (closestCell.figureCents - retainedCents).abs()) {
      closestCell = priceCell;
    }
  }
  return closestCell?.snapshotId;
}

String describeConditionUsed(String usedCondition) => ConditionCode.fromCode(usedCondition)?.label ?? usedCondition;

class RetainedValueDescription extends Equatable {
  const RetainedValueDescription({required this.valueCents, required this.isApproximate, required this.approximateTooltip});

  const RetainedValueDescription.noPrice()
      : valueCents = null,
        isApproximate = false,
        approximateTooltip = null;

  final int? valueCents;
  final bool isApproximate;
  final String? approximateTooltip;

  bool get hasPrice => valueCents != null;

  String get figureText {
    final retainedCents = valueCents;
    return retainedCents == null ? 'pas de prix' : '${isApproximate ? '≈ ' : ''}${formatEuros(retainedCents)}';
  }

  @override
  List<Object?> get props => [valueCents, isApproximate, approximateTooltip];
}

RetainedValueDescription describeRetainedValue(RetainedValue? retainedValue) {
  final retainedCents = retainedValue?.valueCents;
  if (retainedValue == null || retainedCents == null) {
    return const RetainedValueDescription.noPrice();
  }
  final usedCondition = retainedValue.usedCondition;
  return RetainedValueDescription(
    valueCents: retainedCents,
    isApproximate: retainedValue.approximate,
    approximateTooltip:
        retainedValue.approximate && usedCondition != null ? 'estimé à partir de l’état ${describeConditionUsed(usedCondition)}' : null,
  );
}

String describePriceCellNote(PriceCell priceCell) =>
    '${pluralizeFrench(priceCell.listingCount, 'annonce')} · ${formatParisDate(priceCell.observedAt)}${priceCell.isStale ? ' · ancien' : ''}';

String describePriceCellForAccessibility(String sourceLabel, String columnLabel, PriceCell priceCell) =>
    '$sourceLabel, $columnLabel : ${formatEuros(priceCell.figureCents)}, relevé le ${formatParisDate(priceCell.observedAt)}'
    '${priceCell.isStale ? ', ancien' : ''}';

String describeCardReference(CardReference cardReference) {
  final sourceLabel = cardReferenceSourceLabels[cardReference.source] ?? cardReference.source;
  final figureCents = cardReference.figureCents;
  return figureCents == null
      ? '$sourceLabel : —'
      : '$sourceLabel : ${formatEuros(figureCents)} (${formatParisDate(cardReference.observedAt)}${cardReference.isStale ? ', ancien' : ''})';
}

const Map<String, String> _priceSourceLabels = {'ebay': 'eBay', 'cardmarket': 'Cardmarket', 'tcgdex': 'TCGdex'};

const Map<String, String> _unavailabilityLabels = {'missing-key': 'clé manquante', 'blocked': 'bloqué', 'error': 'erreur'};

String describeUnavailablePriceSource(UnavailablePriceSource unavailableSource) =>
    '${_priceSourceLabels[unavailableSource.source] ?? unavailableSource.source} indisponible : '
    '${_unavailabilityLabels[unavailableSource.kind] ?? _unavailabilityLabels['error']}';

String describeRefreshOutcome(List<UnavailablePriceSource> unavailableSources) => unavailableSources.isEmpty
    ? 'Prix relevés.'
    : 'Prix relevés. ${unavailableSources.map(describeUnavailablePriceSource).join(' ; ')}.';

String describeRefreshRefusal(int? remainingMinutes) => remainingMinutes == null
    ? 'Déjà relevé il y a moins de 10 minutes.'
    : 'Déjà relevé il y a moins de 10 minutes : réessayez dans $remainingMinutes min.';
