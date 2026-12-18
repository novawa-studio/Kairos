import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Debts/domain/debt.dart';
import 'package:kairos/layers/functional/Debts/presentation/debts_screen.dart';
import 'package:kairos/layers/technical/Formatting/date_format.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

import '../../../../support/kairos_test_harness.dart';

Map<String, Object?> debtJson({
  required String id,
  required String personName,
  required int amountCents,
  required String direction,
  required String reason,
  required String createdOn,
  String? settledOn,
}) =>
    {
      'id': id,
      'ownerId': 'member-id',
      'personId': 'person-$personName',
      'personName': personName,
      'amountCents': amountCents,
      'direction': direction,
      'reason': reason,
      'purchaseId': null,
      'saleId': null,
      'stockItemId': null,
      'createdOn': createdOn,
      'settledOn': settledOn,
      'stockItemProductName': null,
    };

class DebtsServer {
  DebtsServer({this.createFailure, this.settleFailure}) {
    server = FakeKairosServer(answer);
  }

  final FakeApiResponse? createFailure;
  final FakeApiResponse? settleFailure;
  late final FakeKairosServer server;
  final List<Map<String, Object?>> debts = [
    debtJson(id: 'debt-1', personName: 'Camille', amountCents: 1250, direction: 'i-owe', reason: 'Booster', createdOn: '2026-12-01'),
    debtJson(
      id: 'debt-0',
      personName: 'Lou',
      amountCents: 800,
      direction: 'owed-to-me',
      reason: 'Prêt',
      createdOn: '2026-11-02',
      settledOn: '2026-11-20',
    ),
  ];

  Object? answer(RecordedRequest request) {
    if (request.path == '/api/persons') {
      return [
        {'id': 'person-Camille', 'ownerId': 'member-id', 'name': 'Camille', 'createdAt': '2026-12-01T10:00:00.000Z'},
        {'id': 'person-Lou', 'ownerId': 'member-id', 'name': 'Lou', 'createdAt': '2026-12-01T10:00:00.000Z'},
      ];
    }
    if (request.path == '/api/debts/balances') {
      final openDebts = debts.where((debt) => debt['settledOn'] == null);
      return [
        for (final openDebt in openDebts)
          {
            'personId': openDebt['personId'],
            'personName': openDebt['personName'],
            'owedToMeCents': 0,
            'iOweCents': openDebt['amountCents'],
            'balanceCents': openDebt['direction'] == 'i-owe' ? -(openDebt['amountCents']! as int) : openDebt['amountCents'],
          },
      ];
    }
    if (request.method == 'GET' && request.path == '/api/debts') {
      final wantsSettled = request.query['settled']!.single == 'true';
      return debts.where((debt) => (debt['settledOn'] != null) == wantsSettled).toList();
    }
    if (request.method == 'POST' && request.path == '/api/debts') {
      if (createFailure != null) return createFailure;
      final body = request.body! as Map<String, dynamic>;
      final created = debtJson(
        id: 'debt-2',
        personName: 'Lou',
        amountCents: body['amountCents'] as int,
        direction: body['direction'] as String,
        reason: body['reason'] as String,
        createdOn: body['createdOn'] as String,
      );
      debts.insert(0, created);
      return created;
    }
    if (request.method == 'POST' && request.path == '/api/debts/debt-1/settle') {
      if (settleFailure != null) return settleFailure;
      final settled = debts.firstWhere((debt) => debt['id'] == 'debt-1');
      settled['settledOn'] = (request.body! as Map<String, dynamic>)['settledOn'];
      return settled;
    }
    return const FakeApiResponse(404, 'Introuvable');
  }
}

Future<void> useTallScreen(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('shows balances, open debts and the settled history', (tester) async {
    await useTallScreen(tester);
    final debtsServer = DebtsServer();

    await pumpKairosScreen(tester, const DebtsScreen(), server: debtsServer.server);

    expect(find.text('Soldes par personne'), findsOneWidget);
    expect(find.text('Je dois ${formatEuros(1250)}'), findsOneWidget);
    expect(find.text('DETTES OUVERTES'), findsOneWidget);
    expect(find.text('Camille · Je dois'), findsOneWidget);
    expect(find.text(formatEuros(1250)), findsOneWidget);
    expect(find.text('Booster · 2026-12-01'), findsOneWidget);
    expect(find.text('Lou · On me doit ${formatEuros(800)} · Prêt · réglée le 2026-11-20'), findsNothing);
    expect(debtsServer.server.requestsTo('GET', '/api/debts').map((request) => request.query['settled']!.single), unorderedEquals(['false', 'true']));

    await tester.tap(find.text('Historique des dettes réglées'));
    await tester.pumpAndSettle();

    expect(find.text('Lou · On me doit ${formatEuros(800)} · Prêt · réglée le 2026-11-20'), findsOneWidget);
  });

  testWidgets('validates then creates a debt and empties amount and reason', (tester) async {
    await useTallScreen(tester);
    final debtsServer = DebtsServer();
    await pumpKairosScreen(tester, const DebtsScreen(), server: debtsServer.server);

    await tester.tap(find.text('Ajouter la dette'));
    await tester.pumpAndSettle();
    expect(find.text('Choisissez une personne.'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lou').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ajouter la dette'));
    await tester.pumpAndSettle();
    expect(find.text('Le montant est invalide.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Montant'), '20,5');
    await tester.tap(find.text('Ajouter la dette'));
    await tester.pumpAndSettle();
    expect(find.text('Le motif est obligatoire.'), findsOneWidget);
    expect(debtsServer.server.requestsTo('POST', '/api/debts'), isEmpty);

    await tester.tap(find.byType(DropdownButtonFormField<DebtDirection>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Je dois').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Motif'), '  Carte  ');
    await tester.tap(find.text('Ajouter la dette'));
    await tester.pumpAndSettle();

    expect(debtsServer.server.requestsTo('POST', '/api/debts').single.body, {
      'personId': 'person-Lou',
      'amountCents': 2050,
      'direction': 'i-owe',
      'reason': 'Carte',
      'createdOn': todayAsCalendarDate(),
    });
    expect(find.text('Le motif est obligatoire.'), findsNothing);
    expect(find.text('Lou · Je dois'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Motif')).controller!.text, isEmpty);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Montant')).controller!.text, isEmpty);
    expect(find.text('Lou'), findsWidgets);
    expect(debtsServer.server.requestsTo('GET', '/api/persons'), hasLength(1));
  });

  testWidgets('reports a refused creation in the form and on the page', (tester) async {
    await useTallScreen(tester);
    final debtsServer = DebtsServer(createFailure: const FakeApiResponse(404, 'Introuvable'));
    await pumpKairosScreen(tester, const DebtsScreen(), server: debtsServer.server);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Camille').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Montant'), '3');
    await tester.enterText(find.widgetWithText(TextField, 'Motif'), 'Café');
    await tester.tap(find.text('Ajouter la dette'));
    await tester.pumpAndSettle();

    expect(find.text('La dette n’a pas pu être créée.'), findsOneWidget);
    expect(find.text('Introuvable'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Motif')).controller!.text, 'Café');
  });

  testWidgets('settles an open debt today and moves it to the history', (tester) async {
    await useTallScreen(tester);
    final debtsServer = DebtsServer();
    await pumpKairosScreen(tester, const DebtsScreen(), server: debtsServer.server);

    await tester.tap(find.widgetWithText(FilledButton, 'Réglé'));
    await tester.pumpAndSettle();

    expect(debtsServer.server.requestsTo('POST', '/api/debts/debt-1/settle').single.body, {'settledOn': todayAsCalendarDate()});
    expect(find.widgetWithText(FilledButton, 'Réglé'), findsNothing);
    expect(find.text('Aucune dette ouverte.'), findsNWidgets(2));
  });

  testWidgets('shows the refusal to settle above the open debts', (tester) async {
    await useTallScreen(tester);
    final debtsServer = DebtsServer(settleFailure: const FakeApiResponse(409, 'Dette déjà soldée'));
    await pumpKairosScreen(tester, const DebtsScreen(), server: debtsServer.server);

    await tester.tap(find.widgetWithText(FilledButton, 'Réglé'));
    await tester.pumpAndSettle();

    expect(find.text('Dette déjà soldée'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Réglé'), findsOneWidget);
  });

  testWidgets('opens the persons page to create a person', (tester) async {
    await useTallScreen(tester);
    await pumpKairosScreen(tester, const DebtsScreen(), server: DebtsServer().server);

    await tester.tap(find.text('Créer une personne'));
    await tester.pumpAndSettle();

    expect(find.text('page /personnes'), findsOneWidget);
  });

  testWidgets('offers to retry when the debts cannot be loaded', (tester) async {
    await useTallScreen(tester);
    var isServerDown = true;
    final debtsServer = DebtsServer();
    final failingServer = FakeKairosServer((request) {
      if (isServerDown && request.path == '/api/debts/balances') {
        return const FakeApiResponse(500, 'Kairos rencontre un problème. Réessayez dans un instant.');
      }
      return debtsServer.answer(request);
    });
    await pumpKairosScreen(tester, const DebtsScreen(), server: failingServer);

    expect(find.text('Kairos rencontre un problème. Réessayez dans un instant.'), findsOneWidget);
    expect(find.text('Nouvelle dette'), findsNothing);

    isServerDown = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle dette'), findsOneWidget);
    expect(find.text('Camille · Je dois'), findsOneWidget);
  });
}
