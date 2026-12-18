import 'package:equatable/equatable.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

const String unpaidSaleDebtReason = 'Vente non encore payée';

int? _positiveCentsOf(String amountText) {
  final cents = parseEuroInput(amountText);
  return cents != null && cents > 0 ? cents : null;
}

String summarizeSaleExtras({required String platformFeesText, required String packagingCostText, required String shippingCostText}) {
  final summary = [
    ('frais', _positiveCentsOf(platformFeesText)),
    ('emballage', _positiveCentsOf(packagingCostText)),
    ('port', _positiveCentsOf(shippingCostText)),
  ].where((summaryPart) => summaryPart.$2 != null).map((summaryPart) => '${summaryPart.$1} ${formatEuros(summaryPart.$2!)}').join(' · ');
  return summary.isEmpty ? summary : '${summary[0].toUpperCase()}${summary.substring(1)}';
}

int? parseOptionalCents(String amountText) => amountText.trim().isEmpty ? 0 : parseEuroInput(amountText);

int centsOrZero(String amountText) => parseEuroInput(amountText) ?? 0;

String? _trimmedTextOrNull(String text) => text.trim().isEmpty ? null : text.trim();

class SaleSubmissionInput extends Equatable {
  const SaleSubmissionInput({
    required this.soldOn,
    required this.platform,
    required this.buyerPersonId,
    required this.totalPriceText,
    required this.isShippingIncluded,
    required this.shippingCostText,
    required this.platformFeesText,
    required this.packagingCostText,
    required this.trackingReference,
    required this.stockItemIds,
    required this.isNotYetPaid,
  });

  final String soldOn;
  final String platform;
  final String? buyerPersonId;
  final String totalPriceText;
  final bool isShippingIncluded;
  final String shippingCostText;
  final String platformFeesText;
  final String packagingCostText;
  final String trackingReference;
  final List<String> stockItemIds;
  final bool isNotYetPaid;

  Map<String, Object?> toSaleBody() => {
        'soldOn': soldOn,
        'platform': platform.trim(),
        'buyerPersonId': buyerPersonId,
        'totalPriceCents': parseEuroInput(totalPriceText),
        'shippingIncluded': isShippingIncluded,
        'shippingCostCents': parseOptionalCents(shippingCostText),
        'platformFeesCents': parseOptionalCents(platformFeesText),
        'packagingCostCents': parseOptionalCents(packagingCostText),
        'trackingReference': _trimmedTextOrNull(trackingReference),
        'stockItemIds': stockItemIds,
      };

  Map<String, Object?> toDebtBody({required String saleId, required int? createdTotalPriceCents}) => {
        'personId': buyerPersonId,
        'amountCents': createdTotalPriceCents,
        'direction': 'owed-to-me',
        'reason': unpaidSaleDebtReason,
        'saleId': saleId,
        'createdOn': soldOn,
      };

  @override
  List<Object?> get props => [
        soldOn, platform, buyerPersonId, totalPriceText, isShippingIncluded, shippingCostText, platformFeesText, packagingCostText,
        trackingReference, stockItemIds, isNotYetPaid,
      ];
}

String validateSaleInput(SaleSubmissionInput input) {
  if (input.stockItemIds.isEmpty) {
    return 'Sélectionnez au moins un exemplaire.';
  }
  if (input.platform.trim().isEmpty) {
    return 'La plateforme est obligatoire.';
  }
  if (parseEuroInput(input.totalPriceText) == null) {
    return 'Le prix total est invalide.';
  }
  if (parseOptionalCents(input.shippingCostText) == null) {
    return 'Les frais de port sont invalides.';
  }
  if (parseOptionalCents(input.platformFeesText) == null) {
    return 'Les frais de plateforme sont invalides.';
  }
  if (parseOptionalCents(input.packagingCostText) == null) {
    return 'Le coût d’emballage est invalide.';
  }
  if (input.isNotYetPaid && input.buyerPersonId == null) {
    return 'Choisissez l’acheteur pour enregistrer la dette.';
  }
  return '';
}

String describeDebtCreationFailure(String failureMessage) =>
    'La vente est enregistrée, mais la dette n’a pas pu être créée : $failureMessage Réessayez pour la créer.';
