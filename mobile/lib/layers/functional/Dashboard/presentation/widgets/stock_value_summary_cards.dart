import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Dashboard/domain/dashboard_view.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';
import 'package:kairos/layers/technical/Widgets/signed_amount.dart';

class StockValueSummaryCards extends StatelessWidget {
  const StockValueSummaryCards({super.key, required this.summary});

  final StockValueSummaryView summary;

  @override
  Widget build(BuildContext context) {
    final latentGainPercentText = summary.latentGainPercentText;
    final toneColor = switch (summary.latentGainTone) {
      GainRatioTone.gain => KairosColors.success,
      GainRatioTone.loss => KairosColors.error,
      GainRatioTone.neutral => KairosColors.secondaryText,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HoloCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SummaryLabel('Valeur actuelle'),
              const SizedBox(height: 6),
              Text(
                formatEuros(summary.estimatedValueCents),
                style: kairosFigureStyle.copyWith(fontSize: 30, fontWeight: FontWeight.w700),
              ),
              if (latentGainPercentText != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: toneColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
                      child: Text(latentGainPercentText, style: kairosFigureStyle.copyWith(color: toneColor, fontWeight: FontWeight.w600)),
                    ),
                    const Text(' par rapport au coût d’achat', style: TextStyle(color: KairosColors.secondaryText)),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _SummaryCard(
                label: 'Coût du stock',
                figure: Text(formatEuros(summary.purchaseCostCents), style: kairosFigureStyle.copyWith(fontSize: 18, fontWeight: FontWeight.w600)),
                footLines: [summary.heldItemCountText],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                label: 'Plus-value latente',
                figure: SignedAmount(summary.latentGainCents, fontSize: 18, fontWeight: FontWeight.w600),
                footLines: summary.latentGainFootLines,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryLabel extends StatelessWidget {
  const _SummaryLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(label, style: const TextStyle(fontSize: 13, color: KairosColors.secondaryText));
}

class _HoloCard extends StatelessWidget {
  const _HoloCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(colors: [KairosColors.primary, Color(0xFFA993F0), KairosColors.accent, KairosColors.success]),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: KairosColors.surface, borderRadius: BorderRadius.circular(14)),
          child: child,
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.figure, required this.footLines});

  final String label;
  final Widget figure;
  final List<String> footLines;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryLabel(label),
              const SizedBox(height: 6),
              figure,
              for (final footLine in footLines) ...[
                const SizedBox(height: 4),
                Text(footLine, style: const TextStyle(fontSize: 12, color: KairosColors.secondaryText)),
              ],
            ],
          ),
        ),
      );
}
