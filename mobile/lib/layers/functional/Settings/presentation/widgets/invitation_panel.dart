import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Settings/presentation/invitation_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_panel.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class InvitationPanel extends StatelessWidget {
  const InvitationPanel({super.key});

  static const String invitationSharingHint = 'Envoyez ce lien à la personne invitée : elle peut l’ouvrir, '
      'ou coller le lien ou son code dans l’application Kairos (« J’ai reçu une invitation » sur l’écran de connexion).';

  @override
  Widget build(BuildContext context) => KairosPanel(
        title: "Inviter quelqu'un",
        child: BlocBuilder<InvitationCubit, InvitationState>(
          builder: (context, invitationState) {
            final cubit = context.read<InvitationCubit>();
            final invitationLink = invitationState.invitationLink;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: invitationState.isCreating ? null : cubit.createInvitation,
                    child: invitationState.isCreating
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Créer une invitation'),
                  ),
                ),
                if (invitationState.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner.error(invitationState.errorMessage!),
                ],
                if (invitationLink != null) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    key: ValueKey(invitationLink),
                    initialValue: invitationLink,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: "Lien d'invitation (valable 30 jours)",
                      suffixIcon: IconButton(
                        tooltip: "Copier le lien d'invitation",
                        icon: const Icon(Icons.content_copy),
                        onPressed: cubit.copyInvitationLink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(invitationSharingHint, style: TextStyle(color: KairosColors.secondaryText)),
                ],
                if (invitationState.hasCopiedLink) ...[
                  const SizedBox(height: 8),
                  Semantics(liveRegion: true, child: const Text('Lien copié.')),
                ],
              ],
            );
          },
        ),
      );
}
