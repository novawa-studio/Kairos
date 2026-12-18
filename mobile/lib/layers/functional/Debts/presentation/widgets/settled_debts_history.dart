import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';

class SettledDebtsHistory extends StatelessWidget {
  const SettledDebtsHistory({super.key, required this.settledDebts});

  final List<Debt> settledDebts;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          title: const Text('Historique des dettes réglées'),
          shape: const Border(),
          collapsedShape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            if (settledDebts.isEmpty)
              const Text('Aucune dette réglée.')
            else
              for (final settledDebt in settledDebts)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(describeSettledDebt(settledDebt))),
          ],
        ),
      );
}
