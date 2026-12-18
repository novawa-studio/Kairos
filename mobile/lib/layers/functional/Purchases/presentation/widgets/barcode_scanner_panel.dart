import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';
import 'package:kairos/layers/functional/Purchases/presentation/capture_devices.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';

enum BarcodeCameraState { idle, starting, scanning, denied, unavailable }

class BarcodeScannerPanel extends StatefulWidget {
  const BarcodeScannerPanel({
    super.key,
    required this.photoRecognitionAvailable,
    required this.onCodeSubmitted,
    required this.onFallbackChosen,
  });

  final bool photoRecognitionAvailable;
  final ValueChanged<String> onCodeSubmitted;
  final ValueChanged<AddProductTab> onFallbackChosen;

  @override
  State<BarcodeScannerPanel> createState() => _BarcodeScannerPanelState();
}

class _BarcodeScannerPanelState extends State<BarcodeScannerPanel> with WidgetsBindingObserver {
  final TextEditingController _manualCodeController = TextEditingController();
  BarcodeCameraState _cameraState = BarcodeCameraState.idle;
  String? _lastScannedCode;
  int _cameraSession = 0;

  bool get _isCameraActive => _cameraState == BarcodeCameraState.starting || _cameraState == BarcodeCameraState.scanning;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _manualCodeController.addListener(_refreshSearchAvailability);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _manualCodeController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.hidden || lifecycleState == AppLifecycleState.paused) {
      _stopCamera();
    }
  }

  void _refreshSearchAvailability() => setState(() {});

  void _startCamera() {
    if (_isCameraActive) {
      return;
    }
    setState(() {
      _lastScannedCode = null;
      _cameraState = BarcodeCameraState.starting;
      _cameraSession++;
    });
  }

  void _stopCamera() {
    if (_isCameraActive && mounted) {
      setState(() => _cameraState = BarcodeCameraState.idle);
    }
  }

  void _markCameraStarted() {
    if (mounted && _cameraState == BarcodeCameraState.starting) {
      setState(() => _cameraState = BarcodeCameraState.scanning);
    }
  }

  void _reportCameraFailure(CameraFailure cameraFailure) {
    if (!mounted || !_isCameraActive) {
      return;
    }
    setState(() => _cameraState = cameraFailure == CameraFailure.permissionDenied ? BarcodeCameraState.denied : BarcodeCameraState.unavailable);
  }

  void _acceptScannedCode(String scannedCode) {
    if (!mounted || !_isCameraActive) {
      return;
    }
    setState(() {
      _lastScannedCode = scannedCode;
      _cameraState = BarcodeCameraState.idle;
    });
    _manualCodeController.text = scannedCode;
    widget.onCodeSubmitted(scannedCode);
  }

  void _submitManualCode() {
    if (_manualCodeController.text.trim().isNotEmpty) {
      FocusScope.of(context).unfocus();
      widget.onCodeSubmitted(_manualCodeController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraFallback = describeCameraFallback(photoRecognitionAvailable: widget.photoRecognitionAvailable);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (_isCameraActive)
          KeyedSubtree(
            key: ValueKey(_cameraSession),
            child: context.read<CaptureDevices>().buildBarcodeCamera(
                  BarcodeCameraHandlers(onStarted: _markCameraStarted, onCodeDetected: _acceptScannedCode, onFailure: _reportCameraFailure),
                ),
          ),
        if (_cameraState == BarcodeCameraState.denied)
          _CameraFallbackBanner(
            message: 'Autorisez l’appareil photo dans Paramètres › Applications › Kairos › Autorisations, saisissez le code ci-dessous',
            cameraFallback: cameraFallback,
            onFallbackChosen: widget.onFallbackChosen,
          )
        else if (_cameraState == BarcodeCameraState.unavailable)
          _CameraFallbackBanner(
            message: 'L’appareil photo n’est pas disponible : saisissez le code ci-dessous',
            cameraFallback: cameraFallback,
            onFallbackChosen: widget.onFallbackChosen,
          ),
        if (_isCameraActive)
          OutlinedButton.icon(
            onPressed: _stopCamera,
            icon: _cameraState == BarcodeCameraState.starting
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.stop),
            label: const Text('Arrêter la caméra'),
          )
        else
          FilledButton.icon(
            onPressed: _startCamera,
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(_lastScannedCode == null ? 'Scanner avec la caméra' : 'Scanner un autre code'),
          ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: TextField(
                controller: _manualCodeController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(labelText: 'Code-barres'),
                onSubmitted: (_) => _submitManualCode(),
              ),
            ),
            SizedBox(
              height: 56,
              child: OutlinedButton(
                onPressed: _manualCodeController.text.trim().isEmpty ? null : _submitManualCode,
                child: const Text('Rechercher'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CameraFallbackBanner extends StatelessWidget {
  const _CameraFallbackBanner({required this.message, required this.cameraFallback, required this.onFallbackChosen});

  final String message;
  final CameraFallback cameraFallback;
  final ValueChanged<AddProductTab> onFallbackChosen;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: KairosColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: KairosColors.accent.withValues(alpha: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              const Icon(Icons.warning_amber_outlined, color: KairosColors.accent, size: 20),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('$message '),
                    InkWell(
                      onTap: () => onFallbackChosen(cameraFallback.tab),
                      child: Text(
                        cameraFallback.linkLabel,
                        style: const TextStyle(color: KairosColors.primary, decoration: TextDecoration.underline, decorationColor: KairosColors.primary),
                      ),
                    ),
                    const Text('.'),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
