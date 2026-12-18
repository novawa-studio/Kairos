import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class StatusBanner extends StatelessWidget {
  const StatusBanner.error(this.message, {super.key})
      : color = KairosColors.error,
        icon = Icons.error_outline;

  const StatusBanner.warning(this.message, {super.key})
      : color = KairosColors.accent,
        icon = Icons.warning_amber_outlined;

  const StatusBanner.success(this.message, {super.key})
      : color = KairosColors.success,
        icon = Icons.check_circle_outline;

  const StatusBanner.information(this.message, {super.key})
      : color = KairosColors.primary,
        icon = Icons.info_outline;

  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
}
