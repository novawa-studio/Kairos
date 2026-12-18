import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Dashboard/data/dashboard_repository.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_overview.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_view.dart';
import 'package:kairos/layers/functional/Dashboard/presentation/dashboard_cubit.dart';
import 'package:kairos/layers/functional/Dashboard/presentation/widgets/stock_value_chart.dart';
import 'package:kairos/layers/functional/Dashboard/presentation/widgets/stock_value_summary_cards.dart';
import 'package:kairos/layers/functional/Sales/domain/sale.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/signed_amount.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => DashboardCubit(DashboardRepository(context.read<KairosApi>()))..load(),
        child: const _DashboardView(),
      );
}

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) => BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, dashboardState) {
          final overview = dashboardState.overview;
          return KairosPage(
            title: 'Tableau de bord',
            showsBackButton: false,
            onRefresh: context.read<DashboardCubit>().load,
            children: [
              if (dashboardState.isLoading && overview == null)
                const LinearProgressIndicator()
              else if (dashboardState.hasFailed || overview == null)
                const StatusBanner.error('Impossible de charger le tableau de bord.')
              else ...[
                StockValueSummaryCards(summary: describeStockValueSummary(overview.stockValue)),
                StockValueChartPanel(chartView: buildStockValueChart(overview.valueHistory)),
                _ActivityTiles(overview: overview),
                _RecentSalesPanel(recentSales: overview.recentSales),
              ],
            ],
          );
        },
      );
}

class _ActivityTiles extends StatelessWidget {
  const _ActivityTiles({required this.overview});

  final DashboardOverview overview;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _ActivityTile(
              title: 'Livraisons en cours',
              icon: Icons.local_shipping_outlined,
              figure: Text(describeDeliveriesInProgress(overview), style: kairosFigureStyle.copyWith(fontSize: 20, fontWeight: FontWeight.w600)),
              note: 'colis à recevoir · à expédier',
              onTap: () => context.go('/livraisons'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActivityTile(
              title: 'Dettes ouvertes',
              icon: Icons.account_balance_wallet_outlined,
              figure: SignedAmount(netDebtCentsOf(overview), fontSize: 20, fontWeight: FontWeight.w600),
              note: describeDebtTotals(overview),
              onTap: () => context.go('/dettes'),
            ),
          ),
        ],
      );
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.title, required this.icon, required this.figure, required this.note, required this.onTap});

  final String title;
  final IconData icon;
  final Widget figure;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 18, color: KairosColors.secondaryText),
                    const SizedBox(width: 6),
                    Expanded(child: Text(title, style: const TextStyle(fontSize: 13, color: KairosColors.secondaryText))),
                  ],
                ),
                const SizedBox(height: 8),
                figure,
                const SizedBox(height: 4),
                Text(note, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
              ],
            ),
          ),
        ),
      );
}

class _RecentSalesPanel extends StatelessWidget {
  const _RecentSalesPanel({required this.recentSales});

  final List<SaleSummary> recentSales;

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'Dernières ventes',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: recentSales.isEmpty
            ? const EmptyMessage('Aucune vente.')
            : Column(
                children: [
                  for (final sale in recentSales.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(sale.platform),
                      subtitle: Text(formatCalendarDate(sale.soldOn)),
                      trailing: SignedAmount(sale.netProfitCents),
                      onTap: () => context.go('/ventes'),
                    ),
                ],
              ),
      );
}
