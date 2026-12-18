import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_cubit.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_repository.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class LabelledRowsWording {
  const LabelledRowsWording({required this.title, required this.inputLabel, required this.emptyMessage});

  final String title;
  final String inputLabel;
  final String emptyMessage;
}

class LabelledRowsScreen extends StatelessWidget {
  const LabelledRowsScreen({super.key, required this.endpoint, required this.textField, required this.wording});

  final String endpoint;
  final String textField;
  final LabelledRowsWording wording;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => LabelledRowsCubit(
          LabelledRowsRepository(api: context.read<KairosApi>(), endpoint: endpoint, textField: textField),
        )..load(),
        child: _LabelledRowsView(wording: wording),
      );
}

class _LabelledRowsView extends StatefulWidget {
  const _LabelledRowsView({required this.wording});

  final LabelledRowsWording wording;

  @override
  State<_LabelledRowsView> createState() => _LabelledRowsViewState();
}

class _LabelledRowsViewState extends State<_LabelledRowsView> {
  final _newRowController = TextEditingController();

  @override
  void dispose() {
    _newRowController.dispose();
    super.dispose();
  }

  Future<void> _createRow() async {
    if (await context.read<LabelledRowsCubit>().create(_newRowController.text)) {
      _newRowController.clear();
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<LabelledRowsCubit, LabelledRowsState>(
        builder: (context, rowsState) {
          final cubit = context.read<LabelledRowsCubit>();
          return KairosPage(
            title: widget.wording.title,
            onRefresh: cubit.load,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newRowController,
                      decoration: InputDecoration(labelText: widget.wording.inputLabel),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _createRow(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(height: 56, child: FilledButton(onPressed: rowsState.isMutating ? null : _createRow, child: const Text('Ajouter'))),
                ],
              ),
              if (rowsState.mutationFailureMessage != null) StatusBanner.error(rowsState.mutationFailureMessage!),
              if (rowsState.isLoading)
                const LinearProgressIndicator()
              else if (rowsState.loadFailureMessage != null)
                LoadFailure(message: rowsState.loadFailureMessage!, onRetry: cubit.load)
              else if (rowsState.rows.isEmpty)
                EmptyMessage(widget.wording.emptyMessage)
              else
                Card(
                  child: Column(
                    children: [
                      for (final (index, row) in rowsState.rows.indexed) ...[
                        if (index > 0) const Divider(),
                        rowsState.editedRowId == row.id
                            ? _RowEditor(row: row, inputLabel: widget.wording.inputLabel, isSaving: rowsState.isMutating)
                            : ListTile(
                                title: Text(row.text),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Renommer ${row.text}',
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => cubit.startEditing(row.id),
                                    ),
                                    IconButton(
                                      tooltip: 'Supprimer ${row.text}',
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: rowsState.isMutating ? null : () => cubit.delete(row.id),
                                    ),
                                  ],
                                ),
                              ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

class _RowEditor extends StatefulWidget {
  const _RowEditor({required this.row, required this.inputLabel, required this.isSaving});

  final LabelledRow row;
  final String inputLabel;
  final bool isSaving;

  @override
  State<_RowEditor> createState() => _RowEditorState();
}

class _RowEditorState extends State<_RowEditor> {
  late final TextEditingController _editedTextController = TextEditingController(text: widget.row.text);

  @override
  void dispose() {
    _editedTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LabelledRowsCubit>();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _editedTextController,
            autofocus: true,
            decoration: InputDecoration(labelText: widget.inputLabel, isDense: true),
            onSubmitted: (_) => cubit.rename(widget.row.id, _editedTextController.text),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: cubit.cancelEditing, child: const Text('Annuler')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: widget.isSaving ? null : () => cubit.rename(widget.row.id, _editedTextController.text),
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
