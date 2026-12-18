import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Deliveries/data/deliveries_repository.dart';
import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/deliveries_cubit.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/widgets/delivery_date_dialog.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/widgets/tracking_reference_view.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class DeliveriesScreen extends StatelessWidget {
  const DeliveriesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => DeliveriesCubit(DeliveriesRepository(context.read<KairosApi>()))..load(),
        child: const _DeliveriesView(),
      );
}

class _DeliveriesView extends StatelessWidget {
  const _DeliveriesView();

  Future<void> _askDate(BuildContext context, DeliveryDateKind kind, String earliestDate, DeliveryDateConfirmation onConfirm) {
    context.read<DeliveriesCubit>().clearActionFailure();
    return showDeliveryDateDialog(context, kind: kind, earliestDate: earliestDate, onConfirm: onConfirm);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<DeliveriesCubit, DeliveriesState>(
        builder: (context, deliveriesState) {
          final cubit = context.read<DeliveriesCubit>();
          final actionFailureMessage = deliveriesState.actionFailureMessage;
          final loadFailureMessage = deliveriesState.loadFailureMessage;
          final deliveries = deliveriesState.deliveries;
          return KairosPage(
            title: 'Livraisons',
            onRefresh: cubit.load,
            children: [
              if (actionFailureMessage != null) StatusBanner.error(actionFailureMessage),
              if (deliveriesState.isLoading) const LinearProgressIndicator(),
              if (loadFailureMessage != null) LoadFailure(message: loadFailureMessage, onRetry: cubit.load),
              const _SectionLabel('À recevoir'),
              if (deliveries.incoming.isEmpty && !deliveriesState.isLoading)
                const EmptyMessage('Aucun colis en attente de réception.')
              else
                for (final parcel in deliveries.incoming)
                  _DeliveryCard(
                    key: ValueKey(parcel.purchaseId),
                    title: parcel.title,
                    detail: parcel.detail,
                    productLines: [for (final product in parcel.products) product.displayedText],
                    trackingReference: parcel.trackingReference,
                    confirmLabel: 'Reçu',
                    isRunning: deliveriesState.runningActionKeys.contains(parcel.purchaseId),
                    onConfirm: () => cubit.receiveParcel(parcel.purchaseId, todayAsCalendarDate()),
                    onChooseDate: () => _askDate(
                      context,
                      DeliveryDateKind.reception,
                      parcel.purchasedOn,
                      (chosenDate) => cubit.receiveParcel(parcel.purchaseId, chosenDate),
                    ),
                  ),
              const _SectionLabel('À livrer'),
              if (deliveries.outgoing.isEmpty && !deliveriesState.isLoading)
                const EmptyMessage('Aucun colis en cours de livraison.')
              else
                for (final delivery in deliveries.outgoing)
                  _DeliveryCard(
                    key: ValueKey(delivery.saleId),
                    title: delivery.title,
                    detail: delivery.detail,
                    productLines: const [],
                    trackingReference: delivery.trackingReference,
                    confirmLabel: 'Livré',
                    isRunning: deliveriesState.runningActionKeys.contains(delivery.saleId),
                    onConfirm: () => cubit.markDelivered(delivery.saleId, todayAsCalendarDate()),
                    onChooseDate: () => _askDate(
                      context,
                      DeliveryDateKind.delivery,
                      delivery.soldOn,
                      (chosenDate) => cubit.markDelivered(delivery.saleId, chosenDate),
                    ),
                  ),
            ],
          );
        },
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: KairosColors.secondaryText),
      );
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({
    super.key,
    required this.title,
    required this.detail,
    required this.productLines,
    required this.trackingReference,
    required this.confirmLabel,
    required this.isRunning,
    required this.onConfirm,
    required this.onChooseDate,
  });

  final String title;
  final String detail;
  final List<String> productLines;
  final String? trackingReference;
  final String confirmLabel;
  final bool isRunning;
  final VoidCallback onConfirm;
  final VoidCallback onChooseDate;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(detail, style: const TextStyle(color: KairosColors.secondaryText)),
              if (productLines.isNotEmpty) ...[
                const SizedBox(height: 8),
                for (final productLine in productLines) Text('• $productLine'),
              ],
              const SizedBox(height: 8),
              TrackingReferenceView(trackingReference: trackingReference),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilledButton(
                    onPressed: isRunning ? null : onConfirm,
                    child: isRunning
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(confirmLabel),
                  ),
                  const SizedBox(width: 8),
                  TextButton(onPressed: isRunning ? null : onChooseDate, child: const Text('Autre date')),
                ],
              ),
            ],
          ),
        ),
      );
}
