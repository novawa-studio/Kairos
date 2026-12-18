import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

Color? gainColorOf(int? gainCents) => switch (gainCents) {
      null || 0 => null,
      > 0 => KairosColors.success,
      _ => KairosColors.error,
    };

class SignedAmount extends StatelessWidget {
  const SignedAmount(this.cents, {super.key, this.fontSize, this.fontWeight});

  final int cents;
  final double? fontSize;
  final FontWeight? fontWeight;

  @override
  Widget build(BuildContext context) => Text(
        formatSignedEuros(cents),
        style: kairosFigureStyle.copyWith(color: gainColorOf(cents), fontSize: fontSize, fontWeight: fontWeight),
      );
}
