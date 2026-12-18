import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

typedef PendingConfirmation = Future<String?> Function();

Future<bool> showPendingConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required PendingConfirmation onConfirm,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => _PendingConfirmationDialog(title: title, message: message, confirmLabel: confirmLabel, onConfirm: onConfirm),
  );
  return isConfirmed ?? false;
}

class _PendingConfirmationDialog extends StatefulWidget {
  const _PendingConfirmationDialog({required this.title, required this.message, required this.confirmLabel, required this.onConfirm});

  final String title;
  final String message;
  final String confirmLabel;
  final PendingConfirmation onConfirm;

  @override
  State<_PendingConfirmationDialog> createState() => _PendingConfirmationDialogState();
}

class _PendingConfirmationDialogState extends State<_PendingConfirmationDialog> {
  bool _isConfirming = false;
  String? _failureMessage;

  Future<void> _confirm() async {
    if (_isConfirming) return;
    setState(() {
      _isConfirming = true;
      _failureMessage = null;
    });
    final failureMessage = await widget.onConfirm();
    if (!mounted) return;
    if (failureMessage == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _isConfirming = false;
      _failureMessage = failureMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final failureMessage = _failureMessage;
    return PopScope(
      canPop: !_isConfirming,
      child: AlertDialog(
        title: Text(widget.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.message),
              if (failureMessage != null) ...[const SizedBox(height: 12), StatusBanner.error(failureMessage)],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: _isConfirming ? null : () => Navigator.of(context).pop(false), child: const Text('Retour')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KairosColors.error, foregroundColor: KairosColors.onPrimary),
            onPressed: _isConfirming ? null : _confirm,
            child: _isConfirming
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(widget.confirmLabel),
          ),
        ],
      ),
    );
  }
}
