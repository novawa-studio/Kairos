import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_item.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

String priceColumnKeyOf(StockItem stockItem) {
  final gradingCompany = stockItem.gradingCompany;
  final grade = stockItem.grade;
  if (gradingCompany == null || grade == null) {
    return stockItem.condition;
  }
  return 'graded|${canonicalCompanyName(gradingCompany).toUpperCase()}|${grade.trim().replaceAll(RegExp(r'\s+'), ' ')}';
}

String buildProductPricesPath(StockItem stockItem) =>
    '/produits/${stockItem.productId}?condition=${Uri.encodeComponent(priceColumnKeyOf(stockItem))}';

String describePurchaseCancellation(int purchaseStockItemCount) {
  final deletedContent = purchaseStockItemCount > 1
      ? 'Cet achat et ses $purchaseStockItemCount exemplaires seront supprimés'
      : 'Cet achat et son exemplaire seront supprimés';
  return '$deletedContent, ainsi que les dettes non soldées liées à cet achat ou à ses exemplaires. '
      'L’annulation est refusée si un exemplaire est vendu ou si une dette liée est soldée.';
}

String? _trimmedTextOrNull(String? text) {
  final trimmedText = (text ?? '').trim();
  return trimmedText.isEmpty ? null : trimmedText;
}

class StockItemEditedValues extends Equatable {
  const StockItemEditedValues({
    required this.condition,
    required this.locationId,
    required this.notes,
    required this.gradingCompany,
    required this.grade,
    required this.certificateNumber,
  });

  factory StockItemEditedValues.of(StockItem stockItem) => StockItemEditedValues(
        condition: stockItem.condition,
        locationId: stockItem.locationId,
        notes: stockItem.notes ?? '',
        gradingCompany: stockItem.gradingCompany ?? '',
        grade: stockItem.grade ?? '',
        certificateNumber: stockItem.certificateNumber ?? '',
      );

  final String condition;
  final String? locationId;
  final String notes;
  final String gradingCompany;
  final String grade;
  final String certificateNumber;

  Map<String, Object?> toChangesBody({required bool isGradedCard}) => {
        'condition': condition,
        'locationId': locationId,
        'notes': notes.trim().isEmpty ? null : notes,
        if (isGradedCard) ...{
          'gradingCompany': _trimmedTextOrNull(gradingCompany),
          'grade': _trimmedTextOrNull(grade),
          'certificateNumber': _trimmedTextOrNull(certificateNumber),
        },
      };

  @override
  List<Object?> get props => [condition, locationId, notes, gradingCompany, grade, certificateNumber];
}

class CatalogueChange extends Equatable {
  const CatalogueChange({
    required this.id,
    required this.fieldName,
    required this.previousValue,
    required this.newValue,
    required this.changedAt,
  });

  factory CatalogueChange.fromJson(Map<String, dynamic> json) => CatalogueChange(
        id: json['id'] as String,
        fieldName: json['fieldName'] as String? ?? '',
        previousValue: json['previousValue'],
        newValue: json['newValue'],
        changedAt: json['changedAt'] as String? ?? '',
      );

  final String id;
  final String fieldName;
  final Object? previousValue;
  final Object? newValue;
  final String changedAt;

  String get title => fieldName == '*' ? 'Création du produit' : fieldName;

  String get subtitle {
    final changedOn = changedAt.length >= 10 ? changedAt.substring(0, 10) : changedAt;
    return '$changedOn · ${describeChangedValue(previousValue)} → ${describeChangedValue(newValue)}';
  }

  @override
  List<Object?> get props => [id, fieldName, previousValue, newValue, changedAt];
}

String describeChangedValue(Object? changedValue) => switch (changedValue) {
      null => '—',
      {'barcode': final String barcode} => barcode,
      Map() || List() => jsonEncode(changedValue),
      _ => '$changedValue',
    };
