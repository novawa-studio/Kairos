import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

String normalizePlatformName(String platform) => platform.trim().toLowerCase();

PlatformFeeRate? findPlatformFeeRate(List<PlatformFeeRate> rates, String? platform) {
  final wantedPlatform = normalizePlatformName(platform ?? '');
  if (wantedPlatform.isEmpty) {
    return null;
  }
  return rates.where((rate) => normalizePlatformName(rate.platform) == wantedPlatform).firstOrNull;
}

int computePlatformFeeCents(int totalPriceCents, PlatformFeeRate rate) =>
    (totalPriceCents * rate.feeBasisPoints / maximumFeeBasisPoints).round() + rate.fixedFeeCents;

List<String> mergePlatformSuggestions(List<String> savedPlatforms, List<String> defaultPlatforms) {
  final seenPlatforms = <String>{};
  return [
    for (final platform in [...savedPlatforms, ...defaultPlatforms])
      if (normalizePlatformName(platform) case final normalizedPlatform when normalizedPlatform.isNotEmpty && seenPlatforms.add(normalizedPlatform))
        platform,
  ];
}

int? suggestPlatformFeesCents(List<PlatformFeeRate> rates, String platform, String totalPriceText) {
  final platformFeeRate = findPlatformFeeRate(rates, platform);
  final totalPriceCents = parseEuroInput(totalPriceText);
  return platformFeeRate == null || totalPriceCents == null ? null : computePlatformFeeCents(totalPriceCents, platformFeeRate);
}

int? suggestPackagingCostCents(int? latestPackagingCostCents) =>
    latestPackagingCostCents != null && latestPackagingCostCents > 0 ? latestPackagingCostCents : null;

String typedOrSuggestedAmountText(String? typedText, int? suggestedCents) =>
    typedText ?? (suggestedCents == null ? '' : formatEuroInput(suggestedCents));
