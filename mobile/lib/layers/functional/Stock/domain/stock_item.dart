import 'package:equatable/equatable.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

class StockItem extends Equatable {
  const StockItem({
    required this.id,
    required this.productId,
    required this.purchaseId,
    required this.condition,
    required this.gradingCompany,
    required this.grade,
    required this.certificateNumber,
    required this.allocatedPurchaseCents,
    required this.locationId,
    required this.status,
    required this.notes,
    required this.receivedOn,
    required this.createdAt,
    required this.productName,
    required this.productImageUrl,
    required this.productCategory,
    required this.purchaseTrackingReference,
    required this.purchasedOn,
    this.purchaseStockItemCount,
  });

  factory StockItem.fromJson(Map<String, dynamic> json) => StockItem(
        id: json['id'] as String,
        productId: json['productId'] as String,
        purchaseId: json['purchaseId'] as String,
        condition: json['condition'] as String,
        gradingCompany: json['gradingCompany'] as String?,
        grade: json['grade'] as String?,
        certificateNumber: json['certificateNumber'] as String?,
        allocatedPurchaseCents: (json['allocatedPurchaseCents'] as num).toInt(),
        locationId: json['locationId'] as String?,
        status: StockItemStatus.fromCode(json['status'] as String),
        notes: json['notes'] as String?,
        receivedOn: json['receivedOn'] as String?,
        createdAt: json['createdAt'] as String,
        productName: json['productName'] as String? ?? '',
        productImageUrl: json['productImageUrl'] as String?,
        productCategory: ProductCategory.fromCode(json['productCategory'] as String?),
        purchaseTrackingReference: json['purchaseTrackingReference'] as String?,
        purchasedOn: json['purchasedOn'] as String? ?? '',
        purchaseStockItemCount: (json['purchaseStockItemCount'] as num?)?.toInt(),
      );

  final String id;
  final String productId;
  final String purchaseId;
  final String condition;
  final String? gradingCompany;
  final String? grade;
  final String? certificateNumber;
  final int allocatedPurchaseCents;
  final String? locationId;
  final StockItemStatus status;
  final String? notes;
  final String? receivedOn;
  final String createdAt;
  final String productName;
  final String? productImageUrl;
  final ProductCategory productCategory;
  final String? purchaseTrackingReference;
  final String purchasedOn;
  final int? purchaseStockItemCount;

  String get conditionLabel => conditionLabelOf(condition);

  @override
  List<Object?> get props => [
        id, productId, purchaseId, condition, gradingCompany, grade, certificateNumber, allocatedPurchaseCents, locationId,
        status, notes, receivedOn, createdAt, productName, productImageUrl, productCategory, purchaseTrackingReference,
        purchasedOn, purchaseStockItemCount,
      ];
}
