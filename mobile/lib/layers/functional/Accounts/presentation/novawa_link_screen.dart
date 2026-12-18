import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/auth_layout.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/credentials_form.dart';
import 'package:kairos/layers/technical/AppShell/app_router.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Session/session_repository.dart';

class NovawaLinkScreen extends StatefulWidget {
  const NovawaLinkScreen({super.key, required this.pendingLink});

  final NovawaLinkRequired? pendingLink;

  @override
  State<NovawaLinkScreen> createState() => _NovawaLinkScreenState();
}

class _NovawaLinkScreenState extends State<NovawaLinkScreen> {
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _link(NovawaLinkRequired pendingLink, String email, String password) async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final sessionCubit = context.read<SessionCubit>();
    try {
      final session = await context.read<KairosDependencies>().sessionRepository.linkNovawaWithCredentials(pendingLink.authorization, email, password);
      await sessionCubit.start(session);
    } on KairosApiFailure catch (failure) {
      if (mounted) setState(() => _errorMessage = describeNovawaLinkFailure(failure));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingLink = widget.pendingLink;
    if (pendingLink == null) {
      return AuthLayout(
        title: 'Lier ton compte Novawa',
        children: [
          const Text('Aucune liaison Novawa n’est en cours, ou elle a expiré.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => context.go(loginPath), child: const Text('Retour à la connexion')),
        ],
      );
    }
    final greeting = pendingLink.novawaDisplayName.isEmpty ? '' : 'Bonjour ${pendingLink.novawaDisplayName}. ';
    return AuthLayout(
      title: 'Lier ton compte Novawa',
      children: [
        Text('${greeting}Ton compte Novawa n’est encore lié à aucun compte Kairos. '
            'Connecte-toi une fois avec ton email et ton mot de passe Kairos pour les lier.'),
        const SizedBox(height: 16),
        CredentialsForm(
          submitLabel: 'Lier et se connecter',
          isSubmitting: _isSubmitting,
          isEnabled: !_isSubmitting,
          errorMessage: _errorMessage,
          onSubmit: (email, password) => _link(pendingLink, email, password),
        ),
      ],
    );
  }
}
