import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Accounts/presentation/login_cubit.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/auth_layout.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/credentials_form.dart';
import 'package:kairos/layers/functional/Accounts/presentation/widgets/novawa_sign_in_button.dart';
import 'package:kairos/layers/technical/AppShell/app_router.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<KairosDependencies>();
    return BlocProvider(
      create: (context) => LoginCubit(
        sessionRepository: dependencies.sessionRepository,
        novawaAuthorizer: dependencies.novawaAuthorizer,
        sessionCubit: context.read<SessionCubit>(),
      )..loadSignInOptions(),
      child: const _LoginView(),
    );
  }
}

class _LoginView extends StatelessWidget {
  const _LoginView();

  @override
  Widget build(BuildContext context) {
    final sessionState = context.watch<SessionCubit>().state;
    final expiredNotice = sessionState is SessionSignedOut ? sessionState.notice : null;
    return BlocConsumer<LoginCubit, LoginState>(
      listenWhen: (previous, current) => current.pendingNovawaLink != null && previous.pendingNovawaLink != current.pendingNovawaLink,
      listener: (context, loginState) {
        context.push(novawaLinkPath, extra: loginState.pendingNovawaLink);
        context.read<LoginCubit>().forgetPendingNovawaLink();
      },
      builder: (context, loginState) => AuthLayout(
        title: 'Connexion',
        children: [
          if (expiredNotice != null) ...[StatusBanner.warning(expiredNotice), const SizedBox(height: 16)],
          if (loginState.novawaFailureMessage != null) ...[StatusBanner.warning(loginState.novawaFailureMessage!), const SizedBox(height: 16)],
          CredentialsForm(
            submitLabel: 'Se connecter',
            isSubmitting: loginState.isSubmitting,
            isEnabled: !loginState.isBusy,
            errorMessage: loginState.errorMessage,
            onSubmit: (email, password) => context.read<LoginCubit>().signInWithCredentials(email, password),
          ),
          if (loginState.isNovawaAvailable) ...[
            const SizedBox(height: 16),
            const _OrSeparator(),
            const SizedBox(height: 16),
            NovawaSignInButton(
              isInProgress: loginState.isNovawaInProgress,
              onPressed: loginState.isSubmitting ? null : () => context.read<LoginCubit>().signInWithNovawa(),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(onPressed: () => context.push(invitationPath), child: const Text('J’ai reçu une invitation')),
        ],
      ),
    );
  }
}

class _OrSeparator extends StatelessWidget {
  const _OrSeparator();

  @override
  Widget build(BuildContext context) => const Row(
        children: [
          Expanded(child: Divider()),
          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('ou', style: TextStyle(color: KairosColors.secondaryText))),
          Expanded(child: Divider()),
        ],
      );
}
