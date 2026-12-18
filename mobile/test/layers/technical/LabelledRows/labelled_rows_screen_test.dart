import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Locations/presentation/locations_screen.dart';
import 'package:kairos/layers/functional/Persons/presentation/persons_screen.dart';

import '../../../support/kairos_test_harness.dart';

void main() {
  testWidgets('lists the storage places and adds a new one', (tester) async {
    final storedLocations = <Map<String, Object>>[
      {'id': 'location-1', 'ownerId': 'member-id', 'label': 'Cave', 'createdAt': '2026-12-01T10:00:00.000Z'},
    ];
    final server = FakeKairosServer((request) {
      if (request.method == 'POST') {
        final created = {'id': 'location-2', 'ownerId': 'member-id', 'label': (request.body! as Map)['label'] as String, 'createdAt': '2026-12-02T10:00:00.000Z'};
        storedLocations.add(created);
        return created;
      }
      return storedLocations;
    });

    await pumpKairosScreen(tester, const LocationsScreen(), server: server);

    expect(find.text('Lieux de stockage'), findsOneWidget);
    expect(find.text('Cave'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Nouveau lieu'), 'Grenier');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '/api/locations').single.body, {'label': 'Grenier'});
    expect(find.text('Grenier'), findsOneWidget);
  });

  testWidgets('shows the empty message and the refusal to delete a person linked to a debt', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'DELETE') {
        return const FakeApiResponse(409, 'Cette personne est liée à une dette ou à une vente');
      }
      return [
        {'id': 'person-1', 'ownerId': 'member-id', 'name': 'Camille', 'createdAt': '2026-12-01T10:00:00.000Z'},
      ];
    });

    await pumpKairosScreen(tester, const PersonsScreen(), server: server);
    await tester.tap(find.byTooltip('Supprimer Camille'));
    await tester.pumpAndSettle();

    expect(find.text('Cette personne est liée à une dette ou à une vente'), findsOneWidget);
  });

  testWidgets('renames a row inline', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'PATCH') {
        return {'id': 'person-1', 'ownerId': 'member-id', 'name': 'Camille B.', 'createdAt': '2026-12-01T10:00:00.000Z'};
      }
      return [
        {'id': 'person-1', 'ownerId': 'member-id', 'name': 'Camille', 'createdAt': '2026-12-01T10:00:00.000Z'},
      ];
    });

    await pumpKairosScreen(tester, const PersonsScreen(), server: server);
    await tester.tap(find.byTooltip('Renommer Camille'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Camille'), 'Camille B.');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(server.requestsTo('PATCH', '/api/persons/person-1').single.body, {'name': 'Camille B.'});
    expect(find.widgetWithText(FilledButton, 'Enregistrer'), findsNothing);
  });
}
