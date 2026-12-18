import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class ConditionTag extends StatelessWidget {
  const ConditionTag({super.key, required this.text, required this.tone, this.isSmall = false});

  final String text;
  final ConditionChipTone tone;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final toneColor = switch (tone) {
      ConditionChipTone.primary => KairosColors.primary,
      ConditionChipTone.accent => KairosColors.accent,
      ConditionChipTone.neutral => null,
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isSmall ? 6 : 8, vertical: isSmall ? 1 : 3),
      decoration: BoxDecoration(
        color: toneColor?.withValues(alpha: 0.16) ?? KairosColors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: TextStyle(fontSize: isSmall ? 11 : 12, color: toneColor ?? KairosColors.text)),
    );
  }
}

class OutlinedTag extends StatelessWidget {
  const OutlinedTag(this.text, {super.key, this.isSmall = false});

  final String text;
  final bool isSmall;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: isSmall ? 6 : 8, vertical: isSmall ? 0 : 2),
        decoration: BoxDecoration(border: Border.all(color: KairosColors.border), borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: TextStyle(fontSize: isSmall ? 11 : 12, color: KairosColors.secondaryText)),
      );
}
