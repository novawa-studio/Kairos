import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Deliveries/domain/deliveries.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Widgets/calendar_date_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

typedef DeliveryDateConfirmation = Future<String?> Function(String chosenDate);

Future<void> showDeliveryDateDialog(
  BuildContext context, {
  required DeliveryDateKind kind,
  required String earliestDate,
  required DeliveryDateConfirmation onConfirm,
}) =>
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _DeliveryDateDialog(kind: kind, earliestDate: earliestDate, onConfirm: onConfirm),
    );

class _DeliveryDateDialog extends StatefulWidget {
  const _DeliveryDateDialog({required this.kind, required this.earliestDate, required this.onConfirm});

  final DeliveryDateKind kind;
  final String earliestDate;
  final DeliveryDateConfirmation onConfirm;

  @override
  State<_DeliveryDateDialog> createState() => _DeliveryDateDialogState();
}

class _DeliveryDateDialogState extends State<_DeliveryDateDialog> {
  final String _today = todayAsCalendarDate();
  late String _chosenDate = _today;
  bool _isConfirming = false;
  String? _failureMessage;

  String? get _dateProblem => validateDeliveryDate(_chosenDate, today: _today, earliestDate: widget.earliestDate, kind: widget.kind);

  Future<void> _confirm() async {
    if (_isConfirming) return;
    setState(() {
      _isConfirming = true;
      _failureMessage = null;
    });
    final failureMessage = await widget.onConfirm(_chosenDate);
    if (!mounted) return;
    if (failureMessage == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isConfirming = false;
      _failureMessage = failureMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateProblem = _dateProblem;
    final failureMessage = _failureMessage;
    return PopScope(
      canPop: !_isConfirming,
      child: AlertDialog(
        title: Text(widget.kind.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CalendarDateField(
              label: 'Date',
              calendarDate: _chosenDate,
              earliestDate: widget.earliestDate,
              latestDate: _today,
              errorText: dateProblem,
              enabled: !_isConfirming,
              onChanged: (chosenDate) => setState(() => _chosenDate = chosenDate),
            ),
            if (failureMessage != null) ...[const SizedBox(height: 12), StatusBanner.error(failureMessage)],
          ],
        ),
        actions: [
          TextButton(onPressed: _isConfirming ? null : () => Navigator.of(context).pop(), child: const Text('Retour')),
          FilledButton(
            onPressed: _isConfirming || dateProblem != null ? null : _confirm,
            child: _isConfirming
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(widget.kind.confirmLabel),
          ),
        ],
      ),
    );
  }
}
