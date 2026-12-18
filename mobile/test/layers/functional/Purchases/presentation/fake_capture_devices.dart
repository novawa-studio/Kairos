import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kairos/layers/functional/Purchases/presentation/capture_devices.dart';

const String scannedTestBarcode = '3760123456784';
final List<int> testPhotoBytes = utf8.encode('photo-du-produit');

class FakeCaptureDevices implements CaptureDevices {
  FakeCaptureDevices({this.photoFailure});

  final PhotoCaptureFailure? photoFailure;
  final List<PhotoOrigin> requestedPhotoOrigins = [];

  @override
  Widget buildBarcodeCamera(BarcodeCameraHandlers handlers) => _FakeBarcodeCamera(handlers: handlers);

  @override
  Future<List<int>?> takePhoto(PhotoOrigin origin) async {
    requestedPhotoOrigins.add(origin);
    final failure = photoFailure;
    if (failure != null) {
      throw failure;
    }
    return testPhotoBytes;
  }
}

class _FakeBarcodeCamera extends StatefulWidget {
  const _FakeBarcodeCamera({required this.handlers});

  final BarcodeCameraHandlers handlers;

  @override
  State<_FakeBarcodeCamera> createState() => _FakeBarcodeCameraState();
}

class _FakeBarcodeCameraState extends State<_FakeBarcodeCamera> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.handlers.onStarted());
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          TextButton(onPressed: () => widget.handlers.onCodeDetected(scannedTestBarcode), child: const Text('Détecter le code')),
          TextButton(onPressed: () => widget.handlers.onFailure(CameraFailure.permissionDenied), child: const Text('Refuser l’accès')),
          TextButton(onPressed: () => widget.handlers.onFailure(CameraFailure.unavailable), child: const Text('Caméra absente')),
        ],
      );
}
