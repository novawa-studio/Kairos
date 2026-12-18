import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/novawa_sign_in_button.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/functional/Settings/presentation/novawa_account_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class NovawaAccountPanel extends StatelessWidget {
  const NovawaAccountPanel({super.key});

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: 'Compte Novawa',
        child: BlocBuilder<NovawaAccountCubit, NovawaAccountState>(
          builder: (context, novawaState) {
            final cubit = context.read<NovawaAccountCubit>();
            final linkedAt = novawaState.linkedAt;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (novawaState.noticeMessage != null) ...[
                  StatusBanner.warning(novawaState.noticeMessage!),
                  const SizedBox(height: 16),
                ],
                if (novawaState.identityFailureMessage != null)
                  LoadFailure(message: novawaState.identityFailureMessage!, onRetry: cubit.load)
                else if (linkedAt != null) ...[
                  Text(describeNovawaLinkedSince(linkedAt)),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: novawaState.isUnlinking ? null : cubit.unlinkNovawaAccount,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KairosColors.error,
                        side: const BorderSide(color: KairosColors.error),
                      ),
                      icon: novawaState.isUnlinking
                          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.link_off),
                      label: const Text('Délier mon compte Novawa'),
                    ),
                  ),
                ] else ...[
                  const Text('Liez votre compte Novawa pour vous connecter à Kairos sans mot de passe.'),
                  const SizedBox(height: 16),
                  NovawaSignInButton(
                    label: 'Lier mon compte Novawa',
                    isInProgress: novawaState.isLinking,
                    onPressed: cubit.linkNovawaAccount,
                  ),
                ],
                if (novawaState.unlinkErrorMessage != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner.error(novawaState.unlinkErrorMessage!),
                ],
              ],
            );
          },
        ),
      );
}
