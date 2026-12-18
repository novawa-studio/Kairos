import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/novawa_mark.dart';

class NovawaSignInButton extends StatelessWidget {
  const NovawaSignInButton({super.key, required this.onPressed, this.isInProgress = false, this.label = 'Se connecter avec Novawa'});

  static const Color _buttonBackground = Color(0xFFFFFFFF);
  static const Color _buttonText = Color(0xFF1F1F1F);
  static const Color _buttonBorder = Color(0xFF8C8C8C);

  final VoidCallback? onPressed;
  final bool isInProgress;
  final String label;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: OutlinedButton(
          onPressed: isInProgress ? null : onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: _buttonBackground,
            foregroundColor: _buttonText,
            disabledBackgroundColor: _buttonBackground.withValues(alpha: 0.7),
            disabledForegroundColor: _buttonText.withValues(alpha: 0.6),
            side: const BorderSide(color: _buttonBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isInProgress)
                const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: _buttonText))
              else
                const NovawaMark(size: 21),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _buttonText),
                ),
              ),
            ],
          ),
        ),
      );
}
