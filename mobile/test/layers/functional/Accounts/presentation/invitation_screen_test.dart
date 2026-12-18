import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Accounts/presentation/invitation_screen.dart';
import 'package:kairos/layers/technical/Session/session_cubit.dart';

import '../../../../support/kairos_test_harness.dart';

void main() {
  testWidgets('creates the invited account from a pasted link and signs it in', (tester) async {
    final server = FakeKairosServer((request) => switch (request.path) {
          '/api/invitations/AbC123' => {'available': true},
          '/api/auth/mobile/invitations/AbC123/accept' => {'token': 'kairos_invited', 'user': testMember.toJson()},
          _ => null,
        });
    await pumpKairosScreen(tester, const InvitationScreen(), server: server);

    await tester.enterText(find.widgetWithText(TextFormField, 'Lien ou code d’invitation'), 'https://kairos.novawa.fr/invitation/AbC123');
    await tester.tap(find.widgetWithText(FilledButton, 'Continuer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Nom affiché'), 'Noé');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'noe@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Mot de passe (10 caractères minimum)'), 'long-enough-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Créer mon compte'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/auth/mobile/invitations/AbC123/accept').single.body, {
      'email': 'noe@example.com',
      'displayName': 'Noé',
      'password': 'long-enough-password',
      'deviceName': 'Test',
    });
    final sessionCubit = BlocProvider.of<SessionCubit>(tester.element(find.byType(InvitationScreen)));
    expect(sessionCubit.state, const SessionSignedIn(testMember));
  });

  testWidgets('explains an invitation already used', (tester) async {
    final server = FakeKairosServer((request) => const FakeApiResponse(410, 'Invitation invalide, utilisée ou expirée'));
    await pumpKairosScreen(tester, const InvitationScreen(invitationCode: 'used'), server: server);

    expect(find.textContaining('Cette invitation est invalide, déjà utilisée ou expirée.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Se connecter'), findsOneWidget);
  });
}
