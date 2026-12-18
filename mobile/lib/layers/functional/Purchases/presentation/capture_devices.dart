import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kairos/layers/functional/Purchases/domain/scan_identification.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

enum CameraFailure { permissionDenied, unavailable }

class BarcodeCameraHandlers {
  const BarcodeCameraHandlers({required this.onStarted, required this.onCodeDetected, required this.onFailure});

  final VoidCallback onStarted;
  final ValueChanged<String> onCodeDetected;
  final ValueChanged<CameraFailure> onFailure;
}

enum PhotoOrigin { camera, gallery }

class PhotoCaptureFailure implements Exception {
  const PhotoCaptureFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

const String cameraPermissionDeniedPhotoMessage =
    'Autorisez l’appareil photo dans Paramètres › Applications › Kairos › Autorisations, ou choisissez une photo dans la galerie.';
const String galleryPermissionDeniedPhotoMessage = 'Autorisez l’accès aux photos dans Paramètres › Applications › Kairos › Autorisations.';
const String missingCameraPhotoMessage = 'Aucun appareil photo disponible : choisissez une photo dans la galerie.';
const String unreadablePhotoMessage = 'Cette image ne peut pas être lue.';

abstract interface class CaptureDevices {
  Widget buildBarcodeCamera(BarcodeCameraHandlers handlers);

  Future<List<int>?> takePhoto(PhotoOrigin origin);
}

class DeviceCaptureDevices implements CaptureDevices {
  const DeviceCaptureDevices();

  @override
  Widget buildBarcodeCamera(BarcodeCameraHandlers handlers) => DeviceBarcodeCamera(handlers: handlers);

  @override
  Future<List<int>?> takePhoto(PhotoOrigin origin) async {
    try {
      final takenPhoto = await ImagePicker().pickImage(
        source: origin == PhotoOrigin.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: photoLongestSideInPixels.toDouble(),
        maxHeight: photoLongestSideInPixels.toDouble(),
        imageQuality: photoJpegQuality,
        preferredCameraDevice: CameraDevice.rear,
        requestFullMetadata: false,
      );
      return takenPhoto == null ? null : await takenPhoto.readAsBytes();
    } on PlatformException catch (failure) {
      throw PhotoCaptureFailure(switch (failure.code) {
        'camera_access_denied' => cameraPermissionDeniedPhotoMessage,
        'photo_access_denied' => galleryPermissionDeniedPhotoMessage,
        'no_available_camera' => missingCameraPhotoMessage,
        _ => unreadablePhotoMessage,
      });
    } on FileSystemException {
      throw const PhotoCaptureFailure(unreadablePhotoMessage);
    }
  }
}

const List<BarcodeFormat> scannedBarcodeFormats = [
  BarcodeFormat.ean13,
  BarcodeFormat.ean8,
  BarcodeFormat.upcA,
  BarcodeFormat.upcE,
  BarcodeFormat.code128,
];

class DeviceBarcodeCamera extends StatefulWidget {
  const DeviceBarcodeCamera({super.key, required this.handlers});

  final BarcodeCameraHandlers handlers;

  @override
  State<DeviceBarcodeCamera> createState() => _DeviceBarcodeCameraState();
}

class _DeviceBarcodeCameraState extends State<DeviceBarcodeCamera> {
  final MobileScannerController _scannerController = MobileScannerController(
    formats: scannedBarcodeFormats,
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _hasReportedStart = false;
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();
    _scannerController.addListener(_followCameraState);
  }

  void _followCameraState() {
    if (_hasFinished) {
      return;
    }
    final cameraState = _scannerController.value;
    final cameraError = cameraState.error;
    if (cameraError != null) {
      _hasFinished = true;
      widget.handlers.onFailure(
        cameraError.errorCode == MobileScannerErrorCode.permissionDenied ? CameraFailure.permissionDenied : CameraFailure.unavailable,
      );
      return;
    }
    if (cameraState.isRunning && !_hasReportedStart) {
      _hasReportedStart = true;
      widget.handlers.onStarted();
    }
  }

  void _detectBarcode(BarcodeCapture barcodeCapture) {
    if (_hasFinished) {
      return;
    }
    final detectedCode = barcodeCapture.barcodes.map((barcode) => barcode.rawValue).nonNulls.where((rawValue) => rawValue.isNotEmpty).firstOrNull;
    if (detectedCode == null) {
      return;
    }
    _hasFinished = true;
    unawaited(HapticFeedback.vibrate());
    unawaited(_scannerController.stop());
    widget.handlers.onCodeDetected(detectedCode);
  }

  @override
  void dispose() {
    _scannerController.removeListener(_followCameraState);
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: _detectBarcode,
                errorBuilder: (context, scannerError) => const ColoredBox(color: Colors.black),
              ),
              const _ScanFrame(),
              Positioned(
                top: 8,
                right: 8,
                child: ValueListenableBuilder<MobileScannerState>(
                  valueListenable: _scannerController,
                  builder: (context, cameraState, child) => cameraState.torchState == TorchState.unavailable
                      ? const SizedBox.shrink()
                      : IconButton.filledTonal(
                          tooltip: cameraState.torchState == TorchState.on ? 'Éteindre la lampe' : 'Allumer la lampe',
                          icon: Icon(cameraState.torchState == TorchState.on ? Icons.flash_on : Icons.flash_off),
                          onPressed: () => unawaited(_scannerController.toggleTorch()),
                        ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _ScanFrame extends StatelessWidget {
  const _ScanFrame();

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(
          children: [
            Center(
              child: FractionallySizedBox(
                widthFactor: 0.8,
                heightFactor: 0.45,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white70, width: 2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 12), color: KairosColors.error)),
                ),
              ),
            ),
            const Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Text(
                'Placez le code-barres dans le cadre',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, shadows: [Shadow(blurRadius: 4)]),
              ),
            ),
          ],
        ),
      );
}
