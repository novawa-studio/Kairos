import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/presentation/product_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

class EbaySearchSettingsForm extends StatefulWidget {
  const EbaySearchSettingsForm({super.key, required this.ebayQuery, required this.excludedKeywords, required this.isBusy});

  final String? ebayQuery;
  final List<String> excludedKeywords;
  final bool isBusy;

  @override
  State<EbaySearchSettingsForm> createState() => _EbaySearchSettingsFormState();
}

class _EbaySearchSettingsFormState extends State<EbaySearchSettingsForm> {
  late final TextEditingController _queryController = TextEditingController(text: widget.ebayQuery ?? '');
  final TextEditingController _keywordController = TextEditingController();
  late List<String> _excludedKeywords = [...widget.excludedKeywords];
  String? _savedMessage;

  @override
  void dispose() {
    _queryController.dispose();
    _keywordController.dispose();
    super.dispose();
  }

  void _addTypedKeywords() {
    final typedKeywords = _keywordController.text.split(',').map((keyword) => keyword.trim()).where((keyword) => keyword.isNotEmpty);
    if (typedKeywords.isEmpty) {
      return;
    }
    setState(() {
      _excludedKeywords = [..._excludedKeywords, for (final keyword in typedKeywords) if (!_excludedKeywords.contains(keyword)) keyword];
      _keywordController.clear();
    });
  }

  void _removeKeyword(String removedKeyword) =>
      setState(() => _excludedKeywords = [for (final keyword in _excludedKeywords) if (keyword != removedKeyword) keyword]);

  Future<void> _submit() async {
    _addTypedKeywords();
    final trimmedQuery = _queryController.text.trim();
    final cleanedKeywords = [for (final keyword in _excludedKeywords) if (keyword.trim().isNotEmpty) keyword.trim()];
    final isSaved = await context.read<ProductCubit>().saveEbaySettings(
          ebayQuery: trimmedQuery.isEmpty ? null : trimmedQuery,
          ebayExcludedKeywords: cleanedKeywords,
        );
    if (mounted) {
      setState(() => _savedMessage = isSaved ? 'Réglages enregistrés.' : null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          TextField(
            controller: _queryController,
            decoration: const InputDecoration(labelText: 'Recherche eBay', helperText: 'Laissez vide pour utiliser le nom du produit.'),
          ),
          TextField(
            controller: _keywordController,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Mots exclus',
              helperText: 'Les annonces dont le titre contient un de ces mots sont écartées.',
              helperMaxLines: 2,
              suffixIcon: IconButton(tooltip: 'Ajouter le mot exclu', icon: const Icon(Icons.add), onPressed: _addTypedKeywords),
            ),
            onSubmitted: (_) => _addTypedKeywords(),
          ),
          if (_excludedKeywords.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final keyword in _excludedKeywords)
                  InputChip(
                    label: Text(keyword),
                    deleteButtonTooltipMessage: 'Retirer $keyword',
                    onDeleted: () => _removeKeyword(keyword),
                  ),
              ],
            ),
          Row(
            spacing: 12,
            children: [
              FilledButton(onPressed: widget.isBusy ? null : _submit, child: const Text('Enregistrer')),
              if (_savedMessage != null) Text(_savedMessage!, style: const TextStyle(color: KairosColors.success)),
            ],
          ),
        ],
      );
}
