import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/data/condition_mappings_repository.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/source_conditions_panel.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/title_rules_panel.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class ConditionMappingsScreen extends StatelessWidget {
  const ConditionMappingsScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => ConditionMappingsCubit(ConditionMappingsRepository(context.read<KairosApi>()))..load(),
        child: const _ConditionMappingsView(),
      );
}

class _ConditionMappingsView extends StatelessWidget {
  const _ConditionMappingsView();

  @override
  Widget build(BuildContext context) => BlocBuilder<ConditionMappingsCubit, ConditionMappingsState>(
        buildWhen: (previous, current) =>
            previous.errorMessage != current.errorMessage ||
            previous.isLoading != current.isLoading ||
            previous.loadFailureMessage != current.loadFailureMessage,
        builder: (context, mappingsState) {
          final cubit = context.read<ConditionMappingsCubit>();
          return KairosPage(
            title: "Correspondances d'états",
            onRefresh: cubit.load,
            children: [
              if (mappingsState.errorMessage != null) StatusBanner.error(mappingsState.errorMessage!),
              if (mappingsState.isLoading) const LinearProgressIndicator(),
              if (mappingsState.loadFailureMessage != null) LoadFailure(message: mappingsState.loadFailureMessage!, onRetry: cubit.load),
              const SourceConditionsPanel(),
              const TitleRulesPanel(),
            ],
          );
        },
      );
}
