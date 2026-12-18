import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Deliveries/presentation/widgets/tracking_reference_view.dart';
import 'package:kairos/layers/functional/Sales/data/sales_repository.dart';
import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/functional/Sales/domain/sale_list_view.dart';
import 'package:kairos/layers/functional/Sales/presentation/sales_cubit.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/pending_confirmation_dialog.dart';
import 'package:kairos/layers/technical/Widgets/signed_amount.dart';

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => SalesCubit(SalesRepository(context.read<KairosApi>()))..load(),
        child: const _SalesView(),
      );
}

class _SalesView extends StatelessWidget {
  const _SalesView();

  Future<void> _openNewSale(BuildContext context) async {
    await context.push('/ventes/nouvelle');
    if (context.mounted) {
      await context.read<SalesCubit>().load();
    }
  }

  Future<void> _confirmCancellation(BuildContext context, SaleSummary sale) => showPendingConfirmation(
        context,
        title: 'Annuler la vente ?',
        message: describeSaleCancellation(sale.items.length),
        confirmLabel: 'Annuler la vente',
        onConfirm: () => context.read<SalesCubit>().cancelSale(sale.id),
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<SalesCubit, SalesState>(
        builder: (context, salesState) {
          final cubit = context.read<SalesCubit>();
          final loadFailureMessage = salesState.loadFailureMessage;
          return KairosPage(
            title: 'Ventes',
            onRefresh: cubit.load,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton.icon(
                  onPressed: () => _openNewSale(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Nouvelle vente'),
                ),
              ),
            ],
            children: [
              if (salesState.isLoading) const LinearProgressIndicator(),
              if (loadFailureMessage != null) LoadFailure(message: loadFailureMessage, onRetry: cubit.load),
              if (salesState.sales.isEmpty && !salesState.isLoading && loadFailureMessage == null)
                const EmptyMessage('Aucune vente pour le moment.')
              else
                for (final sale in salesState.sales)
                  _SaleCard(key: ValueKey(sale.id), sale: sale, onCancel: () => _confirmCancellation(context, sale)),
            ],
          );
        },
      );
}

class _SaleCard extends StatelessWidget {
  const _SaleCard({super.key, required this.sale, required this.onCancel});

  final SaleSummary sale;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(describeSaleHeadline(sale), style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(describeSaleProducts(sale), style: const TextStyle(color: KairosColors.secondaryText)),
                    const SizedBox(height: 2),
                    Text(describeSaleQuantity(sale), style: const TextStyle(color: KairosColors.secondaryText)),
                    if (sale.trackingReference != null && sale.trackingReference!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      TrackingReferenceView(trackingReference: sale.trackingReference),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Bénéfice net', style: TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
                  SignedAmount(sale.netProfitCents, fontSize: 18, fontWeight: FontWeight.w600),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: KairosColors.error, visualDensity: VisualDensity.compact),
                    onPressed: onCancel,
                    child: const Text('Annuler la vente'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
