import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';

class DebtBalancesPanel extends StatelessWidget {
  const DebtBalancesPanel({super.key, required this.balances});

  final List<DebtBalance> balances;

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'Soldes par personne',
        child: balances.isEmpty
            ? const EmptyMessage('Aucune dette ouverte.')
            : Column(
                children: [
                  for (final balance in balances)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(balance.personName),
                      trailing: Text(
                        describeBalance(balance.balanceCents),
                        style: kairosFigureStyle.copyWith(color: _toneColorOf(balanceToneOf(balance.balanceCents))),
                      ),
                    ),
                ],
              ),
      );

  Color _toneColorOf(BalanceTone tone) => switch (tone) {
        BalanceTone.neutral => KairosColors.secondaryText,
        BalanceTone.positive => KairosColors.success,
        BalanceTone.negative => KairosColors.error,
      };
}
