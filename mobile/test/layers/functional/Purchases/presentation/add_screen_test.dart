import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairos/layers/functional/Purchases/presentation/add_screen.dart';
import 'package:kairos/layers/functional/Purchases/presentation/capture_devices.dart';

import '../../../../support/kairos_test_harness.dart';
import 'fake_capture_devices.dart';

const Map<String, Object?> etbProductJson = {'id': 'p-etb', 'name': 'ETB Évolutions', 'category': 'pokemon-sealed'};

Map<String, Object?> candidateJson({required String origin, required String label, String? productId, String category = 'toy'}) => {
      'origin': origin,
      'label': label,
      'imageUrl': null,
      'productId': productId,
      'draft': {'name': label, 'category': category},
    };

Object? answerCommonRequests(RecordedRequest request, {bool photoRecognition = true}) => switch ((request.method, request.path)) {
      ('GET', '/api/settings/features') => {'photoRecognition': photoRecognition},
      ('GET', '/api/locations') => [
          {'id': 'location-home', 'label': 'Maison'},
        ],
      ('GET', '/api/persons') => [
          {'id': 'person-1', 'name': 'Camille'},
        ],
      ('GET', '/api/stock-items/grading-companies') => ['PSA'],
      ('POST', '/api/purchases/allocation-preview') => {
          'allocatedPurchaseCents': [2500],
        },
      ('POST', '/api/purchases') => {
          'purchase': {'id': 'purchase-1'},
        },
      _ => const FakeApiResponse(404, 'Introuvable'),
    };

Future<void> pumpAddScreen(
  WidgetTester tester,
  FakeKairosServer server, {
  Map<String, String> queryParameters = const {},
  CaptureDevices? captureDevices,
}) async {
  await tester.binding.setSurfaceSize(const Size(800, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await pumpKairosScreen(
    tester,
    AddScreen(queryParameters: queryParameters, captureDevices: captureDevices ?? FakeCaptureDevices()),
    server: server,
    initialLocation: '/ajouter',
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('records a purchase picked by text search', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'GET' && request.path == '/api/catalogue/search') {
        return {
          'candidates': [candidateJson(origin: 'catalogue', label: 'Lego Technic', productId: 'p-lego')],
          'unavailableSources': const [],
        };
      }
      return answerCommonRequests(request);
    });
    await pumpAddScreen(tester, server, queryParameters: const {'onglet': 'texte'});

    expect(find.text('Ajouter un achat'), findsWidgets);
    expect(find.text('Choisissez un produit pour commencer l’achat.'), findsOneWidget);
    await tapText(tester, 'Jouet');
    await tester.enterText(find.widgetWithText(TextField, 'Rechercher un produit'), 'Lego');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(server.requestsTo('GET', '/api/catalogue/search').single.query, {
      'category': ['toy'],
      'q': ['Lego'],
    });
    await tapText(tester, 'Lego Technic');

    expect(find.text('1 article'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Prix total du lot'), '25');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(server.requestsTo('POST', '/api/purchases/allocation-preview'), hasLength(1));

    await tapText(tester, 'Enregistrer l’achat');

    final purchaseBody = server.requestsTo('POST', '/api/purchases').single.body! as Map<String, dynamic>;
    expect(purchaseBody['totalPriceCents'], 2500);
    expect(purchaseBody['lines'], [
      {
        'productId': 'p-lego',
        'condition': 'new-with-tags',
        'gradingCompany': null,
        'grade': null,
        'certificateNumber': null,
        'locationId': null,
        'allocatedPurchaseCents': null,
      },
    ]);
    expect(find.text('Achat enregistré'), findsOneWidget);
    expect(find.text('Choisissez un produit pour commencer l’achat.'), findsOneWidget);
  });

  testWidgets('refuses to record a purchase without a total price', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'GET' && request.path == '/api/catalogue/search') {
        return {
          'candidates': [candidateJson(origin: 'catalogue', label: 'Lego Technic', productId: 'p-lego')],
        };
      }
      return answerCommonRequests(request);
    });
    await pumpAddScreen(tester, server, queryParameters: const {'onglet': 'texte'});
    await tapText(tester, 'Jouet');
    await tester.enterText(find.widgetWithText(TextField, 'Rechercher un produit'), 'Lego');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tapText(tester, 'Lego Technic');
    await tapText(tester, 'Enregistrer l’achat');

    expect(find.text('Le prix total est invalide.'), findsOneWidget);
    expect(server.requestsTo('POST', '/api/purchases'), isEmpty);
  });

  testWidgets('adds the known product of a scanned barcode', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.path == '/api/scan/barcode/$scannedTestBarcode') {
        return {'barcode': scannedTestBarcode, 'knownProduct': etbProductJson, 'candidates': const [], 'unavailableSources': const []};
      }
      return answerCommonRequests(request);
    });
    await pumpAddScreen(tester, server);

    await tapText(tester, 'Scanner avec la caméra');
    expect(find.text('Arrêter la caméra'), findsOneWidget);
    await tapText(tester, 'Détecter le code');

    expect(server.requestsTo('GET', '/api/scan/barcode/$scannedTestBarcode'), hasLength(1));
    expect(find.text('ETB Évolutions'), findsOneWidget);
    expect(find.text('Scanner un autre code'), findsOneWidget);
  });

  testWidgets('links an unknown barcode to the picked product', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'GET' && request.path == '/api/scan/barcode/$scannedTestBarcode') {
        return {
          'barcode': scannedTestBarcode,
          'knownProduct': null,
          'candidates': [candidateJson(origin: 'catalogue', label: 'Poupée', productId: 'p-doll')],
          'unavailableSources': ['upcitemdb'],
        };
      }
      if (request.method == 'POST' && request.path == '/api/scan/barcode/$scannedTestBarcode/link') {
        return {'ok': true};
      }
      return answerCommonRequests(request);
    });
    await pumpAddScreen(tester, server);

    await tester.enterText(find.widgetWithText(TextField, 'Code-barres'), ' $scannedTestBarcode ');
    await tester.pump();
    await tapText(tester, 'Rechercher');

    expect(find.text('Code inconnu : choisissez le produit ci-dessous, le code-barres lui sera associé.'), findsNothing);
    expect(find.text('Résultats du scan'), findsOneWidget);
    expect(find.text('Sources indisponibles : UPCitemdb'), findsOneWidget);
    expect(find.text('Lier ce code-barres à ce produit'), findsOneWidget);
    await tapText(tester, 'Poupée');

    expect(server.requestsTo('POST', '/api/scan/barcode/$scannedTestBarcode/link').single.body, {'productId': 'p-doll'});
    expect(find.text('Code-barres associé.'), findsOneWidget);
    expect(find.text('1 article'), findsOneWidget);
  });

  testWidgets('asks to pick the product of a barcode nobody knows', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'GET' && request.path == '/api/scan/barcode/$scannedTestBarcode') {
        return {'barcode': scannedTestBarcode, 'knownProduct': null, 'candidates': const [], 'unavailableSources': const []};
      }
      return answerCommonRequests(request);
    });
    await pumpAddScreen(tester, server);

    await tapText(tester, 'Scanner avec la caméra');
    await tapText(tester, 'Détecter le code');

    expect(find.text('Code inconnu : choisissez le produit ci-dessous, le code-barres lui sera associé.'), findsOneWidget);
    expect(find.text('Type de produit'), findsOneWidget);
  });

  testWidgets('rejects an invalid typed barcode', (tester) async {
    final server = FakeKairosServer(answerCommonRequests);
    await pumpAddScreen(tester, server);

    await tester.enterText(find.widgetWithText(TextField, 'Code-barres'), '12345');
    await tester.pump();
    await tapText(tester, 'Rechercher');

    expect(find.text('Code-barres invalide.'), findsOneWidget);
    expect(server.requests.where((request) => request.path.startsWith('/api/scan/')), isEmpty);
  });

  testWidgets('offers the photo when the camera permission is denied', (tester) async {
    final server = FakeKairosServer(answerCommonRequests);
    await pumpAddScreen(tester, server);

    await tapText(tester, 'Scanner avec la caméra');
    await tapText(tester, 'Refuser l’accès');

    expect(
      find.textContaining('Autorisez l’appareil photo dans Paramètres › Applications › Kairos › Autorisations, saisissez le code ci-dessous'),
      findsOneWidget,
    );
    await tapText(tester, 'ou prenez une photo');
    expect(find.text('Photographier le produit'), findsOneWidget);
  });

  testWidgets('offers the text search when the camera is missing and photo recognition is off', (tester) async {
    final server = FakeKairosServer((request) => answerCommonRequests(request, photoRecognition: false));
    await pumpAddScreen(tester, server);

    expect(find.text('Reconnaissance photo désactivée sur ce serveur : utilisez le code-barres ou le texte.'), findsOneWidget);
    expect(find.text('Photo'), findsNothing);
    await tapText(tester, 'Scanner avec la caméra');
    await tapText(tester, 'Caméra absente');

    expect(find.textContaining('L’appareil photo n’est pas disponible : saisissez le code ci-dessous'), findsOneWidget);
    await tapText(tester, 'ou cherchez le produit par son nom');
    expect(find.text('Type de produit'), findsOneWidget);
  });

  testWidgets('adds the product recognised on a photo and withdraws it on request', (tester) async {
    final server = FakeKairosServer((request) {
      if (request.method == 'POST' && request.path == '/api/scan/photo') {
        return {
          'autoPicked': candidateJson(origin: 'catalogue', label: 'ETB Évolutions', productId: 'p-etb', category: 'pokemon-sealed'),
          'candidates': [candidateJson(origin: 'catalogue', label: 'ETB Évolutions', productId: 'p-etb', category: 'pokemon-sealed')],
          'uploadFingerprint': 'fingerprint-1',
          'degradedReasons': ['text-reader-unavailable'],
          'unavailableSources': const [],
        };
      }
      return answerCommonRequests(request);
    });
    final captureDevices = FakeCaptureDevices();
    await pumpAddScreen(tester, server, queryParameters: const {'onglet': 'photo'}, captureDevices: captureDevices);

    await tapText(tester, 'Photographier le produit');

    expect(captureDevices.requestedPhotoOrigins, [PhotoOrigin.camera]);
    expect(server.requestsTo('POST', '/api/scan/photo'), hasLength(1));
    expect(find.text('Produit reconnu : ETB Évolutions.'), findsOneWidget);
    expect(find.text('La lecture du texte est indisponible pour le moment.'), findsOneWidget);
    expect(find.text('1 article'), findsOneWidget);
    expect(find.text('Reprendre une photo'), findsOneWidget);

    await tapText(tester, 'Ce n’est pas le bon');
    expect(find.text('Choisissez un produit pour commencer l’achat.'), findsOneWidget);
  });

  testWidgets('shows why a photo could not be taken', (tester) async {
    final server = FakeKairosServer(answerCommonRequests);
    final captureDevices = FakeCaptureDevices(photoFailure: const PhotoCaptureFailure(missingCameraPhotoMessage));
    await pumpAddScreen(tester, server, queryParameters: const {'onglet': 'photo'}, captureDevices: captureDevices);

    await tapText(tester, 'Photographier le produit');

    expect(find.text(missingCameraPhotoMessage), findsOneWidget);
    expect(server.requestsTo('POST', '/api/scan/photo'), isEmpty);
  });
}
