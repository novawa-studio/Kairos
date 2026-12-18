import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Products/domain/paris_time.dart';
import 'package:kairos/layers/functional/Products/presentation/product_screen.dart';
import 'package:kairos/layers/technical/Formatting/money_format.dart';

import '../../../../support/kairos_test_harness.dart';
import 'product_fixtures.dart';

Future<void> pumpProductScreen(WidgetTester tester, FakeKairosServer server, {String initialLocation = '/produits/p-1'}) async {
  await tester.binding.setSurfaceSize(const Size(800, 3200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await pumpKairosScreen(tester, const ProductScreen(productId: 'p-1'), server: server, initialLocation: initialLocation);
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the product, its value and its prices by source', (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    await pumpProductScreen(tester, FakeKairosServer(answerProductRequests));

    expect(find.text('ETB Évolutions prismatiques'), findsOneWidget);
    expect(find.text('Pokémon scellé'), findsOneWidget);
    expect(find.text('2 exemplaires en stock'), findsOneWidget);
    expect(find.text('Dernier relevé : 10/12/2026 11:00'), findsOneWidget);
    expect(find.text('Valeur retenue · neuf scellé'), findsOneWidget);
    expect(find.text(formatEuros(6000)), findsWidgets);
    expect(find.text(formatEuros(4500)), findsOneWidget);
    expect(find.text(formatSignedEuros(1500)), findsOneWidget);
    expect(find.text('Prix par source'), findsOneWidget);
    expect(find.text(formatEuros(5500)), findsOneWidget);
    expect(find.text('Historique · neuf scellé'), findsOneWidget);
    expect(find.bySemanticsLabel('Historique des prix par source'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
    semanticsHandle.dispose();

    await tapText(tester, 'ouvert complet');

    expect(find.text('Valeur retenue · ouvert complet'), findsOneWidget);
    expect(find.text('≈ ${formatEuros(3000)}'), findsOneWidget);
    expect(find.text('Aucun exemplaire en stock dans cet état'), findsOneWidget);
    expect(find.text('Aucun historique pour cet état.'), findsOneWidget);
  });

  testWidgets('opens on the condition asked by the link', (tester) async {
    await pumpProductScreen(tester, FakeKairosServer(answerProductRequests), initialLocation: '/produits/p-1?condition=opened-complete');

    expect(find.text('Valeur retenue · ouvert complet'), findsOneWidget);
  });

  testWidgets('tells when the product does not exist', (tester) async {
    await pumpProductScreen(tester, FakeKairosServer((request) => const FakeApiResponse(404, 'Produit inconnu')));

    expect(find.text('Produit introuvable.'), findsOneWidget);
  });

  testWidgets('offers to retry when the product cannot be loaded', (tester) async {
    var isServerDown = true;
    final server = FakeKairosServer((request) => isServerDown ? const FakeApiResponse(500, 'Serveur indisponible') : answerProductRequests(request));
    await pumpProductScreen(tester, server);

    expect(find.text('Serveur indisponible'), findsOneWidget);
    isServerDown = false;
    await tapText(tester, 'Réessayer');
    expect(find.text('ETB Évolutions prismatiques'), findsOneWidget);
  });

  testWidgets('refreshes the prices and reports unavailable sources', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '$productPath/refresh-prices') {
        return {
          'unavailableSources': [
            {'source': 'ebay', 'kind': 'missing-key'},
          ],
        };
      }
      return answerProductRequests(request);
    });
    await pumpProductScreen(tester, server);

    await tapText(tester, 'Relever maintenant');

    expect(find.text('Prix relevés. eBay indisponible : clé manquante.'), findsOneWidget);
    expect(server.requestsTo('GET', '$productPath/prices'), hasLength(2));
  });

  testWidgets('explains that prices were refreshed less than ten minutes ago', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '$productPath/refresh-prices') {
        return const FakeApiResponse(429, {
          'statusCode': 429,
          'statusMessage': 'Prix déjà relevés récemment',
          'data': {'retryAfterSeconds': 180, 'remainingMinutes': 3},
        });
      }
      return answerProductRequests(request);
    });
    await pumpProductScreen(tester, server);

    await tapText(tester, 'Relever maintenant');

    expect(find.text('Déjà relevé il y a moins de 10 minutes : réessayez dans 3 min.'), findsOneWidget);
  });

  testWidgets('saves the eBay settings with every product field', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'PATCH' && request.path == productPath) {
        return {...productJson, 'ebayQuery': 'etb prismatique', 'ebayExcludedKeywords': ['lot', 'vide']};
      }
      return answerProductRequests(request);
    });
    await pumpProductScreen(tester, server);

    await tester.enterText(find.widgetWithText(TextField, 'Recherche eBay'), ' etb prismatique ');
    await tester.enterText(find.widgetWithText(TextField, 'Mots exclus'), 'vide');
    await tester.tap(find.byTooltip('Ajouter le mot exclu'));
    await tester.pumpAndSettle();
    expect(find.text('vide'), findsOneWidget);
    await tapText(tester, 'Enregistrer');

    expect(server.requestsTo('PATCH', productPath).single.body, {
      'productType': 'ETB',
      'seriesName': 'Écarlate et Violet',
      'language': 'fr',
      'imageUrl': null,
      'cardmarketProductId': 42,
      'tcgdexCardId': null,
      'ebayQuery': 'etb prismatique',
      'ebayExcludedKeywords': ['lot', 'vide'],
    });
    expect(find.text('Réglages enregistrés.'), findsOneWidget);
  });

  testWidgets('shows the retained listings of a price and excludes one', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '$productPath/excluded-listings') {
        return null;
      }
      return answerProductRequests(request);
    });
    await pumpProductScreen(tester, server);

    await tapText(tester, 'eBay');

    expect(find.text('Annonces retenues · ${formatEuros(6000)}'), findsOneWidget);
    expect(find.text('Relevé le 10/12/2026 · 1 annonce(s)'), findsOneWidget);
    expect(find.text('ETB neuve'), findsOneWidget);
    await tapText(tester, 'Exclure');

    expect(server.requestsTo('POST', '$productPath/excluded-listings').single.body, {'url': 'https://www.ebay.fr/itm/1'});
    expect(find.text('Annonce exclue : un nouveau relevé est programmé.'), findsOneWidget);
    await tapText(tester, 'Fermer');
    expect(find.text('ETB neuve'), findsNothing);
  });

  testWidgets('adds a price seen elsewhere', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '$productPath/manual-prices') {
        return {'ok': true};
      }
      return answerProductRequests(request);
    });
    await pumpProductScreen(tester, server);

    await tapText(tester, 'Ajouter un prix vu');
    final sheet = find.byType(BottomSheet);
    await tester.tap(find.descendant(of: sheet, matching: find.text('Enregistrer')));
    await tester.pumpAndSettle();
    expect(find.text('Le prix est invalide.'), findsOneWidget);

    await tester.enterText(find.descendant(of: sheet, matching: find.widgetWithText(TextFormField, 'Prix vu')), '45');
    await tester.tap(find.descendant(of: sheet, matching: find.text('Enregistrer')));
    await tester.pumpAndSettle();

    expect(server.requestsTo('POST', '$productPath/manual-prices').single.body, {
      'source': 'vinted',
      'kairosCondition': 'sealed-new',
      'priceCents': 4500,
      'observedOn': todayAsParisCalendarDate(),
    });
    expect(find.byType(BottomSheet), findsNothing);
  });
}
