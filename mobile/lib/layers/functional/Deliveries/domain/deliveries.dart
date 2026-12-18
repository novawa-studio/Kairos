import 'package:equatable/equatable.dart';
import 'package:kairos/layers/technical/Formatting/text_format.dart';

int _integerOf(Object? json) => (json as num? ?? 0).toInt();

class IncomingProduct extends Equatable {
  const IncomingProduct({required this.productId, required this.productName, required this.unitCount});

  factory IncomingProduct.fromJson(Map<String, dynamic> json) => IncomingProduct(
        productId: json['productId'] as String,
        productName: json['productName'] as String? ?? '',
        unitCount: _integerOf(json['unitCount']),
      );

  final String productId;
  final String productName;
  final int unitCount;

  String get displayedText => unitCount > 1 ? '$productName ×$unitCount' : productName;

  @override
  List<Object> get props => [productId, productName, unitCount];
}

class IncomingParcel extends Equatable {
  const IncomingParcel({
    required this.purchaseId,
    required this.sellerLabel,
    required this.purchasedOn,
    required this.trackingReference,
    required this.products,
    required this.unitCount,
  });

  factory IncomingParcel.fromJson(Map<String, dynamic> json) => IncomingParcel(
        purchaseId: json['purchaseId'] as String,
        sellerLabel: json['sellerLabel'] as String?,
        purchasedOn: json['purchasedOn'] as String? ?? '',
        trackingReference: json['trackingReference'] as String?,
        products: [for (final product in (json['products'] as List<dynamic>? ?? const [])) IncomingProduct.fromJson(product as Map<String, dynamic>)],
        unitCount: _integerOf(json['unitCount']),
      );

  final String purchaseId;
  final String? sellerLabel;
  final String purchasedOn;
  final String? trackingReference;
  final List<IncomingProduct> products;
  final int unitCount;

  String get title => sellerLabel == null ? 'Colis' : 'Colis de $sellerLabel';

  String get detail => 'Acheté le $purchasedOn · ${pluralizeFrench(unitCount, 'article')}';

  @override
  List<Object?> get props => [purchaseId, sellerLabel, purchasedOn, trackingReference, products, unitCount];
}

class OutgoingDelivery extends Equatable {
  const OutgoingDelivery({required this.saleId, required this.productNames, required this.trackingReference, required this.soldOn});

  factory OutgoingDelivery.fromJson(Map<String, dynamic> json) => OutgoingDelivery(
        saleId: json['saleId'] as String,
        productNames: [for (final productName in (json['productNames'] as List<dynamic>? ?? const [])) productName as String],
        trackingReference: json['trackingReference'] as String?,
        soldOn: json['soldOn'] as String? ?? '',
      );

  final String saleId;
  final List<String> productNames;
  final String? trackingReference;
  final String soldOn;

  String get title => productNames.join(', ');

  String get detail => 'Vendu le $soldOn';

  @override
  List<Object?> get props => [saleId, productNames, trackingReference, soldOn];
}

class Deliveries extends Equatable {
  const Deliveries({this.incoming = const [], this.outgoing = const []});

  factory Deliveries.fromJson(Map<String, dynamic> json) => Deliveries(
        incoming: [for (final parcel in (json['incoming'] as List<dynamic>? ?? const [])) IncomingParcel.fromJson(parcel as Map<String, dynamic>)],
        outgoing: [
          for (final delivery in (json['outgoing'] as List<dynamic>? ?? const [])) OutgoingDelivery.fromJson(delivery as Map<String, dynamic>),
        ],
      );

  final List<IncomingParcel> incoming;
  final List<OutgoingDelivery> outgoing;

  @override
  List<Object> get props => [incoming, outgoing];
}

enum DeliveryDateKind {
  reception('Date de réception', 'Reçu', 'La réception ne peut pas précéder l’achat'),
  delivery('Date de livraison', 'Livré', 'La livraison ne peut pas précéder la vente');

  const DeliveryDateKind(this.title, this.confirmLabel, this.tooEarlyMessage);

  final String title;
  final String confirmLabel;
  final String tooEarlyMessage;
}

final RegExp _calendarDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

bool isIsoCalendarDate(String text) {
  final dateMatch = _calendarDatePattern.firstMatch(text);
  if (dateMatch == null) {
    return false;
  }
  final year = int.parse(dateMatch.group(1)!);
  final month = int.parse(dateMatch.group(2)!);
  final day = int.parse(dateMatch.group(3)!);
  final candidate = DateTime.utc(year, month, day);
  return candidate.year == year && candidate.month == month && candidate.day == day;
}

String? validateDeliveryDate(String chosenDate, {required String today, required String earliestDate, required DeliveryDateKind kind}) {
  if (!isIsoCalendarDate(chosenDate)) {
    return 'Choisissez une date';
  }
  if (chosenDate.compareTo(today) > 0) {
    return 'La date ne peut pas être dans le futur';
  }
  if (chosenDate.compareTo(earliestDate) < 0) {
    return kind.tooEarlyMessage;
  }
  return null;
}

final RegExp _trackingUrlPattern = RegExp(r'^https?://', caseSensitive: false);

bool isTrackingUrl(String trackingReference) => _trackingUrlPattern.hasMatch(trackingReference);
