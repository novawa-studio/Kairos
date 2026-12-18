import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_selection.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';
import 'package:kairos/layers/technical/Widgets/select_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

typedef StockRelocation = Future<String?> Function(String? locationId);

Future<void> showStockLocationDialog(
  BuildContext context, {
  required int selectedCount,
  required List<LabelledRow> locations,
  required StockRelocation onRelocate,
}) =>
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _StockLocationDialog(selectedCount: selectedCount, locations: locations, onRelocate: onRelocate),
    );

class _StockLocationDialog extends StatefulWidget {
  const _StockLocationDialog({required this.selectedCount, required this.locations, required this.onRelocate});

  final int selectedCount;
  final List<LabelledRow> locations;
  final StockRelocation onRelocate;

  @override
  State<_StockLocationDialog> createState() => _StockLocationDialogState();
}

class _StockLocationDialogState extends State<_StockLocationDialog> {
  String? _chosenLocationId;
  bool _isSending = false;
  String? _failureMessage;

  Future<void> _relocate() async {
    if (_isSending) return;
    setState(() {
      _isSending = true;
      _failureMessage = null;
    });
    final failureMessage = await widget.onRelocate(_chosenLocationId);
    if (!mounted) return;
    if (failureMessage == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSending = false;
      _failureMessage = failureMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final failureMessage = _failureMessage;
    return PopScope(
      canPop: !_isSending,
      child: AlertDialog(
        title: Text(describeRelocationTitle(widget.selectedCount)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectField<String>(
              label: 'Nouveau lieu',
              selection: _chosenLocationId,
              isClearable: true,
              helperText: 'Laisser vide pour retirer le lieu.',
              options: [for (final location in widget.locations) SelectOption(location.id, location.text)],
              onChanged: (locationId) => setState(() => _chosenLocationId = locationId),
            ),
            if (failureMessage != null) ...[const SizedBox(height: 12), StatusBanner.error(failureMessage)],
          ],
        ),
        actions: [
          TextButton(onPressed: _isSending ? null : () => Navigator.of(context).pop(), child: const Text('Retour')),
          FilledButton(
            onPressed: _isSending ? null : _relocate,
            child: _isSending ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Déplacer'),
          ),
        ],
      ),
    );
  }
}
