import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/retained_listings.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

RetainedListing listingOf({String title = 'ETB', String? url, String? authorName, bool isExcluded = false, int? shippingCents}) =>
    RetainedListing(
      title: title,
      priceCents: 5000,
      shippingCents: shippingCents,
      sourceCondition: 'Neuf',
      url: url,
      imageUrl: null,
      observedAt: '2026-12-10T10:00:00Z',
      authorName: authorName,
      isExcluded: isExcluded,
    );

PriceCell cellOf(String source, List<RetainedListing> listings) => PriceCell(
      source: source,
      condition: 'sealed-new',
      gradingCompany: null,
      grade: null,
      figureCents: 5000,
      listingCount: listings.length,
      observedAt: '2026-12-10T10:00:00Z',
      snapshotId: 'snapshot',
      isStale: false,
      listings: listings,
    );

void main() {
  test('only links http and https addresses', () {
    expect(safeExternalHref(' https://www.ebay.fr/itm/1 '), 'https://www.ebay.fr/itm/1');
    expect(safeExternalHref('javascript:alert(1)'), isNull);
    expect(safeExternalHref(''), isNull);
    expect(safeExternalHref(null), isNull);
  });

  test('describes the sheet of a cell', () {
    final scannedCell = cellOf('ebay', [listingOf()]);
    expect(describeRetainedListingsTitle(scannedCell), 'Annonces retenues · ${formatEuros(5000)}');
    expect(describeRetainedListingsSubtitle(scannedCell), 'Relevé le 10/12/2026 · 1 annonce(s)');
    expect(describeRetainedListingsSubtitle(cellOf('vinted', [listingOf(authorName: 'Noé')])), 'Relevé le 10/12/2026 · 1 prix saisi(s)');
  });

  test('describes a listing with shipping, author and an unsafe link', () {
    expect(
      describeRetainedListingDetails(listingOf(shippingCents: 500, authorName: 'Noé', url: 'ftp://site')),
      '${formatEuros(5000)} + ${formatEuros(500)} de port · Neuf · 10/12/2026 · Noé · lien non cliquable : ftp://site',
    );
  });

  test('offers exclusion on eBay listings and restoration on excluded ones', () {
    final ebayListing = listingOf(url: 'https://www.ebay.fr/itm/1');
    expect(listingExclusionActionOf(cellOf('ebay', [ebayListing]), ebayListing), ListingExclusionAction.exclude);
    expect(listingExclusionActionOf(cellOf('vinted', [ebayListing]), ebayListing), isNull);
    final excludedListing = listingOf(url: 'https://www.ebay.fr/itm/1', isExcluded: true);
    expect(listingExclusionActionOf(cellOf('ebay', [excludedListing]), excludedListing), ListingExclusionAction.restore);
    expect(listingExclusionActionOf(cellOf('ebay', [listingOf()]), listingOf()), isNull);
  });
}
