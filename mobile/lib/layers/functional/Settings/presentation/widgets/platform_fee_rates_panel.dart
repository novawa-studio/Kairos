import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/domain/platform_fee_rate.dart';
import 'package:kairos/layers/functional/Settings/presentation/platform_fee_rates_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/money_field.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class PlatformFeeRatesPanel extends StatefulWidget {
  const PlatformFeeRatesPanel({super.key});

  @override
  State<PlatformFeeRatesPanel> createState() => _PlatformFeeRatesPanelState();
}

class _PlatformFeeRatesPanelState extends State<PlatformFeeRatesPanel> {
  final _platformController = TextEditingController();
  final _feePercentController = TextEditingController();
  final _fixedFeeController = TextEditingController();

  @override
  void dispose() {
    _platformController.dispose();
    _feePercentController.dispose();
    _fixedFeeController.dispose();
    super.dispose();
  }

  void _fillForm(PlatformFeeRateTexts rateTexts) {
    _platformController.text = rateTexts.platformText;
    _feePercentController.text = rateTexts.feePercentText;
    _fixedFeeController.text = rateTexts.fixedFeeText;
  }

  void _startEditing(PlatformFeeRate rate) {
    _fillForm(PlatformFeeRateTexts.fromRate(rate));
    context.read<PlatformFeeRatesCubit>().startEditing(rate.id);
  }

  void _cancelEditing() {
    _fillForm(const PlatformFeeRateTexts(platformText: '', feePercentText: '', fixedFeeText: ''));
    context.read<PlatformFeeRatesCubit>().cancelEditing();
  }

  Future<void> _saveDraft() async {
    final isSaved = await context.read<PlatformFeeRatesCubit>().save(PlatformFeeRateTexts(
          platformText: _platformController.text,
          feePercentText: _feePercentController.text,
          fixedFeeText: _fixedFeeController.text,
        ));
    if (isSaved && mounted) {
      _fillForm(const PlatformFeeRateTexts(platformText: '', feePercentText: '', fixedFeeText: ''));
    }
  }

  void _deleteRate(PlatformFeeRate rate) {
    final cubit = context.read<PlatformFeeRatesCubit>();
    if (cubit.state.editedRateId == rate.id) {
      _fillForm(const PlatformFeeRateTexts(platformText: '', feePercentText: '', fixedFeeText: ''));
    }
    cubit.deleteRate(rate.id);
  }

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'Plateformes de vente',
        child: BlocBuilder<PlatformFeeRatesCubit, PlatformFeeRatesState>(
          builder: (context, ratesState) {
            final isEditing = ratesState.editedRateId != null;
            return Form(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Les frais d’une vente sont proposés à partir du prix total : commission en pourcentage, plus un montant fixe.',
                    style: TextStyle(color: KairosColors.secondaryText),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _platformController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Plateforme',
                      suffixIcon: PopupMenuButton<String>(
                        tooltip: 'Plateformes suggérées',
                        icon: const Icon(Icons.arrow_drop_down),
                        onSelected: (platform) => _platformController.text = platform,
                        itemBuilder: (context) => [
                          for (final platform in platformSuggestions) PopupMenuItem(value: platform, child: Text(platform)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _feePercentController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Commission', suffixText: '%'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: MoneyField(controller: _fixedFeeController, label: 'Montant fixe')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed: ratesState.isSaving ? null : _saveDraft,
                        child: ratesState.isSaving
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(isEditing ? 'Enregistrer' : 'Ajouter'),
                      ),
                      if (isEditing) TextButton(onPressed: _cancelEditing, child: const Text('Annuler')),
                    ],
                  ),
                  if (ratesState.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    StatusBanner.error(ratesState.errorMessage!),
                  ],
                  const SizedBox(height: 16),
                  if (ratesState.isLoading)
                    const LinearProgressIndicator()
                  else if (ratesState.loadFailureMessage != null)
                    LoadFailure(message: ratesState.loadFailureMessage!, onRetry: context.read<PlatformFeeRatesCubit>().load)
                  else if (ratesState.rates.isEmpty)
                    const EmptyMessage('Aucun tarif enregistré.')
                  else
                    Semantics(
                      label: 'Tarifs des plateformes',
                      container: true,
                      child: Column(
                        children: [
                          for (final rate in ratesState.rates)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(rate.platform),
                              subtitle: Text(describePlatformFeeRate(feeBasisPoints: rate.feeBasisPoints, fixedFeeCents: rate.fixedFeeCents)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Modifier le tarif de ${rate.platform}',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _startEditing(rate),
                                  ),
                                  IconButton(
                                    tooltip: 'Supprimer le tarif de ${rate.platform}',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _deleteRate(rate),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
}
