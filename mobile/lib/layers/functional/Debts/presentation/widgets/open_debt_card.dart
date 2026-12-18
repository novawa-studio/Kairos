import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

class OpenDebtCard extends StatelessWidget {
  const OpenDebtCard({super.key, required this.debt, required this.isSettling, required this.onSettle});

  final Debt debt;
  final bool isSettling;
  final VoidCallback? onSettle;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        Text(describeOpenDebtHeading(debt), style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(formatEuros(debt.amountCents), style: kairosFigureStyle.copyWith(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(describeOpenDebtDetail(debt), style: const TextStyle(color: KairosColors.secondaryText)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: onSettle,
                child: isSettling ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Réglé'),
              ),
            ],
          ),
        ),
      );
}
