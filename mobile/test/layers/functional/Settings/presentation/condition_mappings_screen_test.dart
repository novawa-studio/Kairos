import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Settings/presentation/condition_mappings_screen.dart';
import 'package:kairos/layers/functional/Stock/domain/stock_vocabulary.dart';

import '../../../../support/kairos_test_harness.dart';

class ConditionMappingsServer {
  ConditionMappingsServer({this.ruleCreationFailure}) {
    server = FakeKairosServer(_answer);
  }

  final FakeApiResponse? ruleCreationFailure;
  late final FakeKairosServer server;
  final List<Map<String, Object>> mappings = [
    {'category': 'pokemon-sealed', 'source': 'ebay', 'sourceCondition': 'Neuf', 'kairosCondition': 'sealed-new'},
  ];
  final List<Map<String, Object>> rules = [
    {'id': 'rule-1', 'category': 'pokemon-sealed', 'keywords': ['abîm*', 'cabossé'], 'kairosCondition': 'sealed-damaged-box', 'priority': 20},
  ];

  Object? _answer(RecordedRequest request) {
    switch ((request.method, request.path)) {
      case ('GET', '/api/condition-mappings'):
        return {'mappings': mappings, 'rules': rules};
      case ('PUT', '/api/condition-mappings'):
        final mapping = (request.body! as Map<String, dynamic>).cast<String, Object>();
        mappings
          ..removeWhere((existing) => existing['sourceCondition'] == mapping['sourceCondition'] && existing['category'] == mapping['category'])
          ..add(mapping);
        return mapping;
      case ('DELETE', '/api/condition-mappings'):
        mappings.removeWhere((existing) => existing['sourceCondition'] == request.query['sourceCondition']!.single);
        return null;
      case ('POST', '/api/condition-mappings/title-rules'):
        if (ruleCreationFailure != null) return ruleCreationFailure;
        final rule = {'id': 'rule-2', ...(request.body! as Map<String, dynamic>).cast<String, Object>()};
        rules.add(rule);
        return rule;
      case ('PATCH', '/api/condition-mappings/title-rules/rule-1'):
        rules[0] = {'id': 'rule-1', ...(request.body! as Map<String, dynamic>).cast<String, Object>()};
        return rules[0];
      case ('DELETE', '/api/condition-mappings/title-rules/rule-1'):
        rules.removeAt(0);
        return null;
    }
    return const FakeApiResponse(404, 'Introuvable');
  }
}

Future<void> useTallScreen(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> chooseOption(WidgetTester tester, Finder dropdown, String optionLabel) async {
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(optionLabel).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('lists the source mappings and the title rules', (tester) async {
    await useTallScreen(tester);

    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: ConditionMappingsServer().server);

    expect(find.text("Correspondances d'états"), findsOneWidget);
    expect(find.text('États des sources'), findsOneWidget);
    expect(find.text('Pokémon scellé · ebay · Neuf'), findsOneWidget);
    expect(find.text('Règles sur le titre'), findsOneWidget);
    expect(find.text('Pokémon scellé · abîm*, cabossé'), findsOneWidget);
    expect(find.text('neuf boîte abîmée · priorité 20'), findsOneWidget);
    expect(find.textContaining('abîm* trouve « abîmée »'), findsOneWidget);
  });

  testWidgets('adds a source mapping, keeping only allowed conditions when the category changes', (tester) async {
    await useTallScreen(tester);
    final mappingsServer = ConditionMappingsServer();
    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: mappingsServer.server);

    await chooseOption(tester, find.byType(DropdownButtonFormField<ProductCategory>).first, 'Jouet');
    final newMappingCondition = find.byType(DropdownButtonFormField<ConditionCode>).first;
    expect(find.descendant(of: newMappingCondition, matching: find.text('neuf avec étiquette / emballage')), findsOneWidget);

    await chooseOption(tester, find.byType(DropdownButtonFormField<ConditionCode>).first, 'bon état');
    await tester.enterText(find.widgetWithText(TextField, 'État de la source'), '  Occasion  ');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter').first);
    await tester.pumpAndSettle();

    expect(mappingsServer.server.requestsTo('PUT', '/api/condition-mappings').single.body, {
      'category': 'toy',
      'source': 'ebay',
      'sourceCondition': 'Occasion',
      'kairosCondition': 'good',
    });
    expect(find.text('Jouet · ebay · Occasion'), findsOneWidget);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'État de la source')).controller!.text, isEmpty);
    expect(tester.widget<TextField>(find.widgetWithText(TextField, 'Source')).controller!.text, 'ebay');
  });

  testWidgets('changes and deletes a source mapping right away', (tester) async {
    await useTallScreen(tester);
    final mappingsServer = ConditionMappingsServer();
    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: mappingsServer.server);

    await chooseOption(tester, find.byType(DropdownButtonFormField<ConditionCode>).at(1), 'ouvert complet');

    expect(mappingsServer.server.requestsTo('PUT', '/api/condition-mappings').single.body, {
      'category': 'pokemon-sealed',
      'source': 'ebay',
      'sourceCondition': 'Neuf',
      'kairosCondition': 'opened-complete',
    });

    await tester.tap(find.byTooltip('Supprimer la correspondance Neuf'));
    await tester.pumpAndSettle();

    expect(mappingsServer.server.requestsTo('DELETE', '/api/condition-mappings').single.query, {
      'category': ['pokemon-sealed'],
      'source': ['ebay'],
      'sourceCondition': ['Neuf'],
    });
    expect(find.text('Aucune correspondance.'), findsOneWidget);
  });

  testWidgets('adds a title rule with chips and the keyword still being typed', (tester) async {
    await useTallScreen(tester);
    final mappingsServer = ConditionMappingsServer();
    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: mappingsServer.server);

    final newKeywordField = find.widgetWithText(TextField, 'Mots-clés');
    await tester.enterText(newKeywordField, 'ouvert');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InputChip, 'ouvert'), findsOneWidget);

    await tester.enterText(newKeywordField, 'déballé');
    await tester.enterText(find.widgetWithText(TextField, 'Priorité'), '15');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter').last);
    await tester.pumpAndSettle();

    expect(mappingsServer.server.requestsTo('POST', '/api/condition-mappings/title-rules').single.body, {
      'category': 'pokemon-sealed',
      'keywords': ['ouvert', 'déballé'],
      'kairosCondition': 'opened-incomplete',
      'priority': 15,
    });
    expect(find.text('Pokémon scellé · ouvert, déballé'), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);
  });

  testWidgets('keeps the keywords and shows the refusal of a duplicate rule', (tester) async {
    await useTallScreen(tester);
    final mappingsServer = ConditionMappingsServer(
      ruleCreationFailure: const FakeApiResponse(409, 'Une règle avec ces mots-clés existe déjà pour cette catégorie'),
    );
    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: mappingsServer.server);

    await tester.enterText(find.widgetWithText(TextField, 'Mots-clés'), 'cabossé');
    await tester.tap(find.widgetWithText(FilledButton, 'Ajouter').last);
    await tester.pumpAndSettle();

    expect(find.text('Une règle avec ces mots-clés existe déjà pour cette catégorie'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'cabossé'), findsOneWidget);
  });

  testWidgets('edits a title rule inline then deletes it', (tester) async {
    await useTallScreen(tester);
    final mappingsServer = ConditionMappingsServer();
    await pumpKairosScreen(tester, const ConditionMappingsScreen(), server: mappingsServer.server);

    await tester.tap(find.byTooltip('Modifier la règle abîm*, cabossé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Retirer cabossé'));
    await tester.pumpAndSettle();
    await chooseOption(tester, find.byType(DropdownButtonFormField<ConditionCode>).last, 'ouvert incomplet');
    await tester.enterText(find.widgetWithText(TextField, 'Priorité').last, '30');
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();

    expect(mappingsServer.server.requestsTo('PATCH', '/api/condition-mappings/title-rules/rule-1').single.body, {
      'category': 'pokemon-sealed',
      'keywords': ['abîm*'],
      'kairosCondition': 'opened-incomplete',
      'priority': 30,
    });
    expect(find.widgetWithText(FilledButton, 'Enregistrer'), findsNothing);
    expect(find.text('ouvert incomplet · priorité 30'), findsOneWidget);

    await tester.tap(find.byTooltip('Supprimer la règle abîm*'));
    await tester.pumpAndSettle();

    expect(mappingsServer.server.requestsTo('DELETE', '/api/condition-mappings/title-rules/rule-1'), hasLength(1));
    expect(find.text('Aucune règle.'), findsOneWidget);
  });
}
