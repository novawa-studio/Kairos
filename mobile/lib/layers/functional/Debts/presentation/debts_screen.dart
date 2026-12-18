import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Debts/data/debts_repository.dart';
import 'package:kairos/layers/functional/Debts/presentation/debts_cubit.dart';
import 'package:kairos/layers/functional/Debts/presentation/widgets/debt_balances_panel.dart';
import 'package:kairos/layers/functional/Debts/presentation/widgets/debt_form.dart';
import 'package:kairos/layers/functional/Debts/presentation/widgets/open_debt_card.dart';
import 'package:kairos/layers/functional/Debts/presentation/widgets/settled_debts_history.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class DebtsScreen extends StatelessWidget {
  const DebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<KairosApi>();
    return BlocProvider(
      create: (context) => DebtsCubit(debtsRepository: DebtsRepository(api), personsRepository: PersonsRepository(api))..load(),
      child: const _DebtsView(),
    );
  }
}

class _DebtsView extends StatelessWidget {
  const _DebtsView();

  @override
  Widget build(BuildContext context) => BlocBuilder<DebtsCubit, DebtsState>(
        builder: (context, debtsState) {
          final cubit = context.read<DebtsCubit>();
          return KairosPage(
            title: 'Dettes',
            onRefresh: cubit.load,
            children: [
              if (debtsState.loadFailureMessage != null)
                LoadFailure(message: debtsState.loadFailureMessage!, onRetry: cubit.load)
              else if (!debtsState.hasLoaded)
                const LoadingIndicator()
              else ...[
                DebtBalancesPanel(balances: debtsState.balances),
                const KairosPanel(title: 'Nouvelle dette', child: DebtForm()),
                const _SectionLabel('Dettes ouvertes'),
                if (debtsState.pageErrorMessage != null) StatusBanner.error(debtsState.pageErrorMessage!),
                if (debtsState.openDebts.isEmpty)
                  const EmptyMessage('Aucune dette ouverte.')
                else
                  for (final openDebt in debtsState.openDebts)
                    OpenDebtCard(
                      debt: openDebt,
                      isSettling: debtsState.settlingDebtId == openDebt.id,
                      onSettle: debtsState.settlingDebtId == null ? () => cubit.settleDebt(openDebt.id) : null,
                    ),
                SettledDebtsHistory(settledDebts: debtsState.settledDebts),
              ],
            ],
          );
        },
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.2, color: KairosColors.secondaryText),
        ),
      );
}
