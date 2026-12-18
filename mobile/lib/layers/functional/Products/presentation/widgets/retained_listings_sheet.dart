import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/price_overview.dart';
import 'package:kairos/layers/functional/Products/domain/retained_listings.dart';
import 'package:kairos/layers/functional/Products/presentation/product_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> showRetainedListingsSheet(BuildContext context, String snapshotId) {
  final productCubit = context.read<ProductCubit>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => BlocProvider.value(
      value: productCubit,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scrollController) => BlocBuilder<ProductCubit, ProductState>(
          builder: (context, productState) {
            final priceCell = productState.cellOfSnapshot(snapshotId);
            return priceCell == null
                ? const SizedBox.shrink()
                : _RetainedListingsContent(priceCell: priceCell, isBusy: productState.isBusy, scrollController: scrollController);
          },
        ),
      ),
    ),
  );
}

class _RetainedListingsContent extends StatelessWidget {
  const _RetainedListingsContent({required this.priceCell, required this.isBusy, required this.scrollController});

  final PriceCell priceCell;
  final bool isBusy;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(describeRetainedListingsTitle(priceCell), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(describeRetainedListingsSubtitle(priceCell), style: const TextStyle(color: KairosColors.secondaryText)),
          const SizedBox(height: 16),
          if (priceCell.listings.isEmpty)
            const Text('Aucune annonce retenue pour ce relevé.')
          else
            for (final (listingIndex, listing) in priceCell.listings.indexed) ...[
              if (listingIndex > 0) const Divider(height: 24),
              _RetainedListingTile(priceCell: priceCell, listing: listing, isBusy: isBusy),
            ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fermer')),
          ),
        ],
      );
}

class _RetainedListingTile extends StatelessWidget {
  const _RetainedListingTile({required this.priceCell, required this.listing, required this.isBusy});

  final PriceCell priceCell;
  final RetainedListing listing;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductCubit>();
    final externalHref = safeExternalHref(listing.url);
    final listingUrl = listing.url ?? '';
    final exclusionAction = listingExclusionActionOf(priceCell, listing);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        if (externalHref == null)
          Text(listing.title, style: const TextStyle(fontWeight: FontWeight.w600))
        else
          InkWell(
            onTap: () => unawaited(launchUrl(Uri.parse(externalHref), mode: LaunchMode.externalApplication)),
            child: Text(
              listing.title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: KairosColors.primary,
                decoration: TextDecoration.underline,
                decorationColor: KairosColors.primary,
              ),
            ),
          ),
        Text(describeRetainedListingDetails(listing), style: const TextStyle(color: KairosColors.secondaryText)),
        switch (exclusionAction) {
          ListingExclusionAction.restore => Row(
              spacing: 8,
              children: [
                const Chip(label: Text('exclue'), visualDensity: VisualDensity.compact),
                OutlinedButton(onPressed: isBusy ? null : () => cubit.restoreListing(listingUrl), child: const Text('Rétablir')),
              ],
            ),
          ListingExclusionAction.exclude =>
            OutlinedButton(onPressed: isBusy ? null : () => cubit.excludeListing(listingUrl), child: const Text('Exclure')),
          null => const SizedBox.shrink(),
        },
      ],
    );
  }
}
