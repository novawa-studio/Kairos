import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Settings/presentation/widgets/about_panel.dart';
import 'package:kairos/layers/technical/AppShell/app_version.dart';
import 'package:kairos/layers/technical/AppShell/server_address.dart';

void main() {
  testWidgets('shows the app version and opens the legal pages of the Kairos site', (tester) async {
    final openedPages = <Uri>[];

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AboutPanel(openPage: (pageUri) async {
          openedPages.add(pageUri);
          return true;
        }),
      ),
    ));

    expect(find.text('À propos'), findsOneWidget);
    expect(find.text('Kairos $appVersionName'), findsOneWidget);

    await tester.tap(find.text('Conditions d’utilisation'));
    await tester.tap(find.text('Politique de confidentialité'));
    await tester.pump();

    expect(openedPages, [kairosPageUri('/conditions-utilisation'), kairosPageUri('/confidentialite')]);
  });
}
