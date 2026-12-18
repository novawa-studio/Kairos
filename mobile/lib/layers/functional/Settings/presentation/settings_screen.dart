import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Settings/data/account_settings_repository.dart';
import 'package:kairos/layers/functional/Settings/data/platform_fee_rates_repository.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/functional/Settings/presentation/invitation_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/novawa_account_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/platform_fee_rates_cubit.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/about_panel.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/invitation_panel.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/novawa_account_panel.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/platform_fee_rates_panel.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';

const String conditionMappingsPath = '/reglages/correspondances';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.queryParameters = const {}});

  final Map<String, String> queryParameters;

  @override
  Widget build(BuildContext context) {
    final api = context.read<KairosApi>();
    final dependencies = context.read<KairosDependencies>();
    final accountSettingsRepository = AccountSettingsRepository(api);
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (context) => InvitationCubit(accountSettingsRepository)),
        BlocProvider(create: (context) => PlatformFeeRatesCubit(PlatformFeeRatesRepository(api))..load()),
        BlocProvider(
          create: (context) => NovawaAccountCubit(
            repository: accountSettingsRepository,
            sessionRepository: dependencies.sessionRepository,
            novawaAuthorizer: dependencies.novawaAuthorizer,
            initialNotice: describeNovawaReturnNotice(queryParameters['novawa']),
          )..load(),
        ),
      ],
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([context.read<PlatformFeeRatesCubit>().load(), context.read<NovawaAccountCubit>().load()]);
  }

  @override
  Widget build(BuildContext context) {
    final isAdministrator = context.select<SessionCubit, bool>((sessionCubit) => sessionCubit.signedInUser?.isAdmin ?? false);
    final isNovawaAvailable = context.select<NovawaAccountCubit, bool>((novawaCubit) => novawaCubit.state.isAvailable);
    return KairosPage(
      title: 'Réglages',
      onRefresh: () => _refresh(context),
      children: [
        if (isAdministrator) const InvitationPanel(),
        const PlatformFeeRatesPanel(),
        if (isNovawaAvailable) const NovawaAccountPanel(),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => context.push(conditionMappingsPath),
            icon: const Icon(Icons.swap_horiz),
            label: const Text("Correspondances d'états"),
          ),
        ),
        const AboutPanel(),
      ],
    );
  }
}
