import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/auth_layout.dart';
import 'package:kairos/layers/technical/AppShell/app_router.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api_failure.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

enum _InvitationStep { askingCode, checking, unavailable, available }

class InvitationScreen extends StatefulWidget {
  const InvitationScreen({super.key, this.invitationCode});

  final String? invitationCode;

  @override
  State<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends State<InvitationScreen> {
  final _codeFormKey = GlobalKey<FormState>();
  final _accountFormKey = GlobalKey<FormState>();
  final _typedInvitationController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  _InvitationStep _step = _InvitationStep.askingCode;
  String? _invitationCode;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final givenCode = widget.invitationCode;
    if (givenCode != null && givenCode.isNotEmpty) {
      _checkInvitation(givenCode);
    }
  }

  @override
  void dispose() {
    _typedInvitationController.dispose();
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkInvitation(String invitationCode) async {
    setState(() {
      _invitationCode = invitationCode;
      _step = _InvitationStep.checking;
    });
    try {
      await context.read<KairosDependencies>().sessionRepository.isInvitationAvailable(invitationCode);
      if (mounted) setState(() => _step = _InvitationStep.available);
    } on KairosApiFailure {
      if (mounted) setState(() => _step = _InvitationStep.unavailable);
    }
  }

  Future<void> _createAccount() async {
    final invitationCode = _invitationCode;
    if (invitationCode == null || !(_accountFormKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    final sessionCubit = context.read<SessionCubit>();
    try {
      final session = await context.read<KairosDependencies>().sessionRepository.acceptInvitation(
            invitationCode: invitationCode,
            email: _emailController.text,
            displayName: _displayNameController.text,
            password: _passwordController.text,
          );
      await sessionCubit.start(session);
    } on KairosApiFailure catch (failure) {
      if (mounted) setState(() => _errorMessage = describeInvitationFailure(failure));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _requireText(String? typedText) => (typedText ?? '').trim().isEmpty ? 'Champ requis' : null;

  @override
  Widget build(BuildContext context) => switch (_step) {
        _InvitationStep.askingCode => AuthLayout(
            title: 'Invitation',
            children: [
              Form(
                key: _codeFormKey,
                child: TextFormField(
                  controller: _typedInvitationController,
                  decoration: const InputDecoration(labelText: 'Lien ou code d’invitation'),
                  validator: (typedInvitation) => invitationCodeOf(typedInvitation ?? '') == null ? 'Lien ou code invalide' : null,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (_codeFormKey.currentState?.validate() ?? false) {
                    _checkInvitation(invitationCodeOf(_typedInvitationController.text)!);
                  }
                },
                child: const Text('Continuer'),
              ),
              TextButton(onPressed: () => context.go(loginPath), child: const Text('Retour à la connexion')),
            ],
          ),
        _InvitationStep.checking => const AuthLayout(title: 'Invitation', children: [Center(child: CircularProgressIndicator())]),
        _InvitationStep.unavailable => AuthLayout(
            title: 'Invitation',
            children: [
              const StatusBanner.error('Cette invitation est invalide, déjà utilisée ou expirée.\n'
                  'Votre compte est déjà créé ? Connectez-vous avec l’email et le mot de passe choisis à l’inscription.'),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => context.go(loginPath), child: const Text('Se connecter')),
            ],
          ),
        _InvitationStep.available => AuthLayout(
            title: 'Créer votre compte',
            children: [
              Form(
                key: _accountFormKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _displayNameController,
                        decoration: const InputDecoration(labelText: 'Nom affiché'),
                        autofillHints: const [AutofillHints.name],
                        validator: _requireText,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(labelText: 'Email'),
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: _requireText,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _passwordController,
                        decoration: const InputDecoration(labelText: 'Mot de passe (10 caractères minimum)'),
                        obscureText: true,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (typedPassword) => (typedPassword ?? '').length < 10 ? '10 caractères minimum' : null,
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorMessage != null) ...[const SizedBox(height: 16), StatusBanner.error(_errorMessage!)],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSubmitting ? null : _createAccount,
                child: _isSubmitting
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Créer mon compte'),
              ),
            ],
          ),
      };
}
