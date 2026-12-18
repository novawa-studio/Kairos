import 'package:equatable/equatable.dart';

int _integerOf(Object? json) => (json as num? ?? 0).toInt();

class SaleItem extends Equatable {
  const SaleItem({required this.stockItemId, required this.productName, required this.netProfitCents});

  factory SaleItem.fromJson(Map<String, dynamic> json) => SaleItem(
        stockItemId: json['stockItemId'] as String,
        productName: json['productName'] as String? ?? '',
        netProfitCents: _integerOf(json['netProfitCents']),
      );

  final String stockItemId;
  final String productName;
  final int netProfitCents;

  @override
  List<Object> get props => [stockItemId, productName, netProfitCents];
}

class SaleSummary extends Equatable {
  const SaleSummary({
    required this.id,
    required this.soldOn,
    required this.platform,
    required this.totalPriceCents,
    required this.trackingReference,
    required this.deliveredOn,
    required this.saleNetCents,
    required this.netProfitCents,
    required this.items,
  });

  factory SaleSummary.fromJson(Map<String, dynamic> json) => SaleSummary(
        id: json['id'] as String,
        soldOn: json['soldOn'] as String? ?? '',
        platform: json['platform'] as String? ?? '',
        totalPriceCents: _integerOf(json['totalPriceCents']),
        trackingReference: json['trackingReference'] as String?,
        deliveredOn: json['deliveredOn'] as String?,
        saleNetCents: _integerOf(json['saleNetCents']),
        netProfitCents: _integerOf(json['netProfitCents']),
        items: [for (final saleItem in (json['items'] as List<dynamic>? ?? const [])) SaleItem.fromJson(saleItem as Map<String, dynamic>)],
      );

  final String id;
  final String soldOn;
  final String platform;
  final int totalPriceCents;
  final String? trackingReference;
  final String? deliveredOn;
  final int saleNetCents;
  final int netProfitCents;
  final List<SaleItem> items;

  @override
  List<Object?> get props => [id, soldOn, platform, totalPriceCents, trackingReference, deliveredOn, saleNetCents, netProfitCents, items];
}
