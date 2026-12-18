import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

const String manualEntryTitle = 'Prix saisi manuellement';

String? safeExternalHref(String? url) {
  final trimmedUrl = url?.trim();
  if (trimmedUrl == null || trimmedUrl.isEmpty) {
    return null;
  }
  final parsedUrl = Uri.tryParse(trimmedUrl);
  return parsedUrl != null && (parsedUrl.scheme == 'http' || parsedUrl.scheme == 'https') && parsedUrl.host.isNotEmpty ? trimmedUrl : null;
}

bool isManualPriceCell(PriceCell priceCell) =>
    priceCell.listings.any((listing) => listing.authorName != null || listing.title == manualEntryTitle);

String describeRetainedListingsTitle(PriceCell priceCell) => 'Annonces retenues · ${formatEuros(priceCell.figureCents)}';

String describeRetainedListingsSubtitle(PriceCell priceCell) =>
    'Relevé le ${formatParisDate(priceCell.observedAt)} · ${priceCell.listingCount} ${isManualPriceCell(priceCell) ? 'prix saisi(s)' : 'annonce(s)'}';

String describeRetainedListingDetails(RetainedListing listing) {
  final shippingCents = listing.shippingCents;
  final sourceCondition = listing.sourceCondition;
  final observedAt = listing.observedAt;
  final authorName = listing.authorName;
  final url = listing.url;
  return [
    formatEuros(listing.priceCents),
    if (shippingCents != null) ' + ${formatEuros(shippingCents)} de port',
    if (sourceCondition != null && sourceCondition.isNotEmpty) ' · $sourceCondition',
    if (observedAt != null && observedAt.isNotEmpty) ' · ${formatParisDate(observedAt)}',
    if (authorName != null && authorName.isNotEmpty) ' · $authorName',
    if (url != null && url.isNotEmpty && safeExternalHref(url) == null) ' · lien non cliquable : $url',
  ].join();
}

enum ListingExclusionAction { exclude, restore }

ListingExclusionAction? listingExclusionActionOf(PriceCell priceCell, RetainedListing listing) {
  final url = listing.url;
  if (url == null || url.isEmpty) {
    return null;
  }
  if (listing.isExcluded) {
    return ListingExclusionAction.restore;
  }
  return priceCell.source == 'ebay' ? ListingExclusionAction.exclude : null;
}
