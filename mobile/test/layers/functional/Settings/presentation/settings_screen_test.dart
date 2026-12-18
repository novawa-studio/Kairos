import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Accounts/domain/sign_in_failures.dart';
import 'package:kairos/layers/functional/Settings/domain/account_settings.dart';
import 'package:kairos/layers/functional/Settings/presentation/settings_screen.dart';
import 'package:kairos/layers/technical/AppShell/app_version.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';
import 'package:kairos/layers/technical/Session/novawa_authorizer.dart';

import '../../../../support/kairos_test_harness.dart';

class SettingsServer {
  SettingsServer({
    this.isNovawaConfigured = false,
    this.linkedAt,
    this.invitationFailure,
    this.exchangeFailure,
  }) {
    server = FakeKairosServer(_answer);
  }

  final bool isNovawaConfigured;
  final FakeApiResponse? invitationFailure;
  final FakeApiResponse? exchangeFailure;
  String? linkedAt;
  late final FakeKairosServer server;
  final List<Map<String, Object>> rates = [
    {'id': 'rate-1', 'ownerId': 'member-id', 'platform': 'eBay', 'feeBasisPoints': 1290, 'fixedFeeCents': 30},
    {'id': 'rate-2', 'ownerId': 'member-id', 'platform': 'Vinted', 'feeBasisPoints': 500, 'fixedFeeCents': 0},
  ];

  Object? _answer(RecordedRequest request) => switch ((request.method, request.path)) {
        ('GET', '/api/auth/sign-in-options') => {'novawa': isNovawaConfigured},
        ('GET', '/api/auth/novawa/identity') => isNovawaConfigured ? {'linkedAt': linkedAt} : const FakeApiResponse(404, 'Connexion Novawa désactivée'),
        ('DELETE', '/api/auth/novawa/identity') => _unlink(),
        ('POST', '/api/auth/mobile/novawa/exchange') => exchangeFailure ?? _link(),
        ('POST', '/api/invitations') => invitationFailure ?? {'code': 'Zx81_invitation-code', 'expiresAt': '2027-01-17T10:00:00.000Z'},
        ('GET', '/api/platform-fee-rates') => rates,
        ('POST', '/api/platform-fee-rates') => _createRate(request.body! as Map<String, dynamic>),
        ('PATCH', '/api/platform-fee-rates/rate-1') => _updateRate(request.body! as Map<String, dynamic>),
        ('DELETE', '/api/platform-fee-rates/rate-1') => _deleteRate(),
        _ => const FakeApiResponse(404, 'Introuvable'),
      };

  Object? _unlink() {
    linkedAt = null;
    return null;
  }

  Object _link() {
    linkedAt = '2026-12-18T12:00:00.000Z';
    return {'status': 'linked'};
  }

  Object _createRate(Map<String, dynamic> draft) {
    final created = {'id': 'rate-3', 'ownerId': 'member-id', ...draft.cast<String, Object>()};
    rates.add(created);
    return created;
  }

  Object _updateRate(Map<String, dynamic> draft) {
    rates[0] = {'id': 'rate-1', 'ownerId': 'member-id', ...draft.cast<String, Object>()};
    return rates[0];
  }

  Object? _deleteRate() {
    rates.removeAt(0);
    return null;
  }
}

Future<void> useTallScreen(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<String> completeNovawaInBrowser(Uri startUrl, String callbackScheme) async =>
    '$callbackScheme://callback?code=novawa-grant&state=${startUrl.queryParameters['appState']}';

Widget settingsWithNovawaBrowser(FakeKairosServer server, BrowserAuthentication authenticateInBrowser, {Map<String, String> queryParameters = const {}}) =>
    RepositoryProvider<KairosDependencies>.value(
      value: buildTestDependencies(server, authenticateInBrowser: authenticateInBrowser),
      child: SettingsScreen(queryParameters: queryParameters),
    );

void main() {
  testWidgets('shows the member settings without invitation nor Novawa when it is not configured', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer();

    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server);

    expect(find.text('Réglages'), findsOneWidget);
    expect(find.text("Inviter quelqu'un"), findsNothing);
    expect(find.text('Compte Novawa'), findsNothing);
    expect(find.text('Plateformes de vente'), findsOneWidget);
    expect(find.text('eBay'), findsOneWidget);
    expect(find.text('12,9 % + ${formatEuros(30)}'), findsOneWidget);
    expect(find.text('5 %'), findsOneWidget);
    expect(find.text('À propos'), findsOneWidget);
    expect(find.text('Kairos $appVersionName'), findsOneWidget);
    expect(find.text('Conditions d’utilisation'), findsOneWidget);
    expect(find.text('Politique de confidentialité'), findsOneWidget);
  });

  testWidgets('opens the condition mappings page', (tester) async {
    await useTallScreen(tester);
    await pumpKairosScreen(tester, const SettingsScreen(), server: SettingsServer().server);

    await tester.tap(find.text("Correspondances d'états"));
    await tester.pumpAndSettle();

    expect(find.text('page /reglages/correspondances'), findsOneWidget);
  });

  testWidgets('lets an administrator create an invitation link and copy it', (tester) async {
    await useTallScreen(tester);
    String? copiedText;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (methodCall) async {
      if (methodCall.method == 'Clipboard.setData') {
        copiedText = (methodCall.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final settingsServer = SettingsServer();
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server, user: testAdministrator);

    await tester.tap(find.text('Créer une invitation'));
    await tester.pumpAndSettle();

    final invitationLink = invitationLinkOf('Zx81_invitation-code');
    expect(settingsServer.server.requestsTo('POST', '/api/invitations'), hasLength(1));
    expect(find.widgetWithText(TextFormField, invitationLink), findsOneWidget);
    expect(find.textContaining('J’ai reçu une invitation'), findsOneWidget);

    await tester.tap(find.byTooltip("Copier le lien d'invitation"));
    await tester.pumpAndSettle();

    expect(copiedText, invitationLink);
    expect(find.text('Lien copié.'), findsOneWidget);
  });

  testWidgets('reports a refused invitation', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(invitationFailure: const FakeApiResponse(403, 'Réservé aux administrateurs'));
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server, user: testAdministrator);

    await tester.tap(find.text('Créer une invitation'));
    await tester.pumpAndSettle();

    expect(find.text("Impossible de créer l'invitation."), findsOneWidget);
  });

  testWidgets('validates then adds a platform fee rate and empties the form', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer();
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server);

    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('La plateforme est obligatoire.'), findsOneWidget);

    await tester.tap(find.byTooltip('Plateformes suggérées'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cardmarket').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Commission'), '150');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('La commission doit être un pourcentage entre 0 et 100.'), findsOneWidget);
    expect(settingsServer.server.requestsTo('POST', '/api/platform-fee-rates'), isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'Commission'), '5 %');
    await tester.enterText(find.widgetWithText(TextFormField, 'Montant fixe'), '0,25');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(settingsServer.server.requestsTo('POST', '/api/platform-fee-rates').single.body, {
      'platform': 'Cardmarket',
      'feeBasisPoints': 500,
      'fixedFeeCents': 25,
    });
    expect(find.text('Cardmarket'), findsOneWidget);
    expect(find.text('5 % + ${formatEuros(25)}'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Plateforme')).controller!.text, isEmpty);
    expect(find.text('La commission doit être un pourcentage entre 0 et 100.'), findsNothing);
  });

  testWidgets('edits a platform fee rate in the form', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer();
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server);

    await tester.tap(find.byTooltip('Modifier le tarif de eBay'));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Commission')).controller!.text, '12,9');
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Montant fixe')).controller!.text, '0,30');
    expect(find.widgetWithText(TextButton, 'Annuler'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Commission'), '13');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(settingsServer.server.requestsTo('PATCH', '/api/platform-fee-rates/rate-1').single.body, {
      'platform': 'eBay',
      'feeBasisPoints': 1300,
      'fixedFeeCents': 30,
    });
    expect(find.text('13 % + ${formatEuros(30)}'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Ajouter'), findsOneWidget);
  });

  testWidgets('deleting the rate being edited resets the form', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer();
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server);

    await tester.tap(find.byTooltip('Modifier le tarif de eBay'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Supprimer le tarif de eBay'));
    await tester.pumpAndSettle();

    expect(settingsServer.server.requestsTo('DELETE', '/api/platform-fee-rates/rate-1'), hasLength(1));
    expect(find.text('eBay'), findsNothing);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Plateforme')).controller!.text, isEmpty);
    expect(find.widgetWithText(FilledButton, 'Ajouter'), findsOneWidget);
  });

  testWidgets('shows the linked Novawa account and unlinks it', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(isNovawaConfigured: true, linkedAt: '2026-12-10T12:00:00.000Z');
    await pumpKairosScreen(tester, const SettingsScreen(), server: settingsServer.server);

    expect(find.text('Compte Novawa'), findsOneWidget);
    expect(find.text('Votre compte Kairos est lié à votre compte Novawa depuis le 10/12/2026.'), findsOneWidget);

    await tester.tap(find.text('Délier mon compte Novawa'));
    await tester.pumpAndSettle();

    expect(settingsServer.server.requestsTo('DELETE', '/api/auth/novawa/identity'), hasLength(1));
    expect(find.text('Liez votre compte Novawa pour vous connecter à Kairos sans mot de passe.'), findsOneWidget);
    expect(find.text('Lier mon compte Novawa'), findsOneWidget);
  });

  testWidgets('links the Novawa account through the browser with the signed-in token', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(isNovawaConfigured: true);
    await pumpKairosScreen(tester, settingsWithNovawaBrowser(settingsServer.server, completeNovawaInBrowser), server: settingsServer.server);

    await tester.tap(find.text('Lier mon compte Novawa'));
    await tester.pumpAndSettle();

    final exchangeBody = settingsServer.server.requestsTo('POST', '/api/auth/mobile/novawa/exchange').single.body! as Map<String, dynamic>;
    expect(exchangeBody['code'], 'novawa-grant');
    expect(exchangeBody['deviceName'], 'Test');
    expect(find.text('Votre compte Kairos est lié à votre compte Novawa depuis le 18/12/2026.'), findsOneWidget);
  });

  testWidgets('explains that the Novawa account is already linked elsewhere', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(
      isNovawaConfigured: true,
      exchangeFailure: const FakeApiResponse(409, 'Ce compte Kairos est déjà lié à un autre compte Novawa.'),
    );
    await pumpKairosScreen(tester, settingsWithNovawaBrowser(settingsServer.server, completeNovawaInBrowser), server: settingsServer.server);

    await tester.tap(find.text('Lier mon compte Novawa'));
    await tester.pumpAndSettle();

    expect(find.text(novawaAlreadyLinkedMessage), findsOneWidget);
  });

  testWidgets('does nothing when the Novawa browser step is cancelled', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(isNovawaConfigured: true);
    await pumpKairosScreen(
      tester,
      settingsWithNovawaBrowser(settingsServer.server, (startUrl, callbackScheme) async => throw PlatformException(code: 'CANCELED')),
      server: settingsServer.server,
    );

    await tester.tap(find.text('Lier mon compte Novawa'));
    await tester.pumpAndSettle();

    expect(settingsServer.server.requestsTo('POST', '/api/auth/mobile/novawa/exchange'), isEmpty);
    expect(find.text(novawaSignInFailedMessage), findsNothing);
    expect(find.text('Lier mon compte Novawa'), findsOneWidget);
  });

  testWidgets('reports a failed Novawa browser step', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(isNovawaConfigured: true);
    await pumpKairosScreen(
      tester,
      settingsWithNovawaBrowser(settingsServer.server, (startUrl, callbackScheme) async => 'fr.novawa.kairos://callback?state=wrong'),
      server: settingsServer.server,
    );

    await tester.tap(find.text('Lier mon compte Novawa'));
    await tester.pumpAndSettle();

    expect(find.text(novawaSignInFailedMessage), findsOneWidget);
  });

  testWidgets('shows the Novawa notice carried by the page address', (tester) async {
    await useTallScreen(tester);
    final settingsServer = SettingsServer(isNovawaConfigured: true);

    await pumpKairosScreen(tester, const SettingsScreen(queryParameters: {'novawa': 'deja-lie'}), server: settingsServer.server);

    expect(find.text(novawaAlreadyLinkedMessage), findsOneWidget);
  });
}
