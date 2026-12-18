import 'package:equatable/equatable.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

const int maximumFeeBasisPoints = 10000;

const List<String> platformSuggestions = ['Vinted', 'eBay', 'Leboncoin', 'Cardmarket', 'Main propre'];

class PlatformFeeRate extends Equatable {
  const PlatformFeeRate({required this.id, required this.platform, required this.feeBasisPoints, required this.fixedFeeCents});

  factory PlatformFeeRate.fromJson(Map<String, dynamic> json) => PlatformFeeRate(
        id: json['id'] as String,
        platform: json['platform'] as String,
        feeBasisPoints: (json['feeBasisPoints'] as num).toInt(),
        fixedFeeCents: (json['fixedFeeCents'] as num).toInt(),
      );

  final String id;
  final String platform;
  final int feeBasisPoints;
  final int fixedFeeCents;

  @override
  List<Object> get props => [id, platform, feeBasisPoints, fixedFeeCents];
}

class PlatformFeeRateDraft extends Equatable {
  const PlatformFeeRateDraft({required this.platform, required this.feeBasisPoints, required this.fixedFeeCents});

  final String platform;
  final int feeBasisPoints;
  final int fixedFeeCents;

  Map<String, Object> toJson() => {'platform': platform, 'feeBasisPoints': feeBasisPoints, 'fixedFeeCents': fixedFeeCents};

  @override
  List<Object> get props => [platform, feeBasisPoints, fixedFeeCents];
}

class PlatformFeeRateTexts extends Equatable {
  const PlatformFeeRateTexts({required this.platformText, required this.feePercentText, required this.fixedFeeText});

  factory PlatformFeeRateTexts.fromRate(PlatformFeeRate rate) => PlatformFeeRateTexts(
        platformText: rate.platform,
        feePercentText: formatFeePercentInput(rate.feeBasisPoints),
        fixedFeeText: rate.fixedFeeCents > 0 ? formatEuroInput(rate.fixedFeeCents) : '',
      );

  final String platformText;
  final String feePercentText;
  final String fixedFeeText;

  @override
  List<Object> get props => [platformText, feePercentText, fixedFeeText];
}

sealed class PlatformFeeRateDraftOutcome {
  const PlatformFeeRateDraftOutcome();
}

class AcceptedPlatformFeeRateDraft extends PlatformFeeRateDraftOutcome {
  const AcceptedPlatformFeeRateDraft(this.draft);

  final PlatformFeeRateDraft draft;
}

class RejectedPlatformFeeRateDraft extends PlatformFeeRateDraftOutcome {
  const RejectedPlatformFeeRateDraft(this.errorMessage);

  final String errorMessage;
}

int? parseFeePercentInput(String typedPercent) {
  final feeBasisPoints = parseEuroInput(typedPercent.replaceFirst('%', ''));
  return feeBasisPoints != null && feeBasisPoints <= maximumFeeBasisPoints ? feeBasisPoints : null;
}

String formatFeePercentInput(int feeBasisPoints) {
  final wholePercent = feeBasisPoints ~/ 100;
  final hundredthsOfPercent = feeBasisPoints % 100;
  if (hundredthsOfPercent == 0) {
    return '$wholePercent';
  }
  final fractionDigits = hundredthsOfPercent.toString().padLeft(2, '0').replaceFirst(RegExp(r'0$'), '');
  return '$wholePercent,$fractionDigits';
}

String describePlatformFeeRate({required int feeBasisPoints, required int fixedFeeCents}) {
  final percentPart = '${formatFeePercentInput(feeBasisPoints)} %';
  return fixedFeeCents > 0 ? '$percentPart + ${formatEuros(fixedFeeCents)}' : percentPart;
}

int? _amountOrZero(String typedAmount, int? Function(String typedAmount) parseAmount) =>
    typedAmount.trim().isEmpty ? 0 : parseAmount(typedAmount);

PlatformFeeRateDraftOutcome buildPlatformFeeRateDraft(PlatformFeeRateTexts rateTexts) {
  final platform = rateTexts.platformText.trim();
  if (platform.isEmpty) {
    return const RejectedPlatformFeeRateDraft('La plateforme est obligatoire.');
  }
  final feeBasisPoints = _amountOrZero(rateTexts.feePercentText, parseFeePercentInput);
  if (feeBasisPoints == null) {
    return const RejectedPlatformFeeRateDraft('La commission doit être un pourcentage entre 0 et 100.');
  }
  final fixedFeeCents = _amountOrZero(rateTexts.fixedFeeText, parseEuroInput);
  if (fixedFeeCents == null) {
    return const RejectedPlatformFeeRateDraft('Le montant fixe est invalide.');
  }
  return AcceptedPlatformFeeRateDraft(PlatformFeeRateDraft(platform: platform, feeBasisPoints: feeBasisPoints, fixedFeeCents: fixedFeeCents));
}
