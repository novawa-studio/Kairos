import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/data/scan_repository.dart';
import 'package:kairos/layers/functional/Purchases/presentation/capture_devices.dart';
import 'package:kairos/layers/functional/Purchases/presentation/photo_identification_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/product_candidate_picker.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class PhotoCapturePanel extends StatelessWidget {
  const PhotoCapturePanel({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => PhotoIdentificationCubit(context.read<ScanRepository>()),
        child: BlocListener<PurchaseFormCubit, PurchaseFormState>(
          listenWhen: (previous, current) => previous.recordedPurchaseCount != current.recordedPurchaseCount,
          listener: (context, formState) => context.read<PhotoIdentificationCubit>().confirmPurchasedPick(formState.recordedProductIds),
          child: const _PhotoCaptureView(),
        ),
      );
}

class _PhotoCaptureView extends StatefulWidget {
  const _PhotoCaptureView();

  @override
  State<_PhotoCaptureView> createState() => _PhotoCaptureViewState();
}

class _PhotoCaptureViewState extends State<_PhotoCaptureView> {
  Uint8List? _previewBytes;

  Future<void> _capture(PhotoOrigin photoOrigin) async {
    final photoCubit = context.read<PhotoIdentificationCubit>();
    final purchaseFormCubit = context.read<PurchaseFormCubit>();
    if (photoCubit.state.isAnalysing) {
      return;
    }
    final List<int>? photoBytes;
    try {
      photoBytes = await context.read<CaptureDevices>().takePhoto(photoOrigin);
    } on PhotoCaptureFailure catch (failure) {
      photoCubit.reportCaptureFailure(failure.message);
      return;
    }
    if (photoBytes == null || !mounted) {
      return;
    }
    final capturedBytes = Uint8List.fromList(photoBytes);
    setState(() => _previewBytes = capturedBytes);
    final autoPickedProduct = await photoCubit.analyse(photoBytes);
    if (autoPickedProduct != null) {
      purchaseFormCubit.addLine(autoPickedProduct);
    }
  }

  void _rejectAutoPick() {
    final withdrawnProductId = context.read<PhotoIdentificationCubit>().rejectAutoPick();
    if (withdrawnProductId != null) {
      context.read<PurchaseFormCubit>().removeLatestLineOfProduct(withdrawnProductId);
    }
  }

  void _pickProduct(ProductReference product) {
    context.read<PhotoIdentificationCubit>().recordPick(product);
    context.read<PurchaseFormCubit>().addLine(product);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PhotoIdentificationCubit, PhotoIdentificationState>(
        builder: (context, photoState) {
          final previewBytes = _previewBytes;
          final autoPickedProduct = photoState.autoPickedProduct;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Semantics(
                label: 'Photographier le produit',
                button: true,
                excludeSemantics: true,
                child: FilledButton.icon(
                  onPressed: photoState.isAnalysing ? null : () => _capture(PhotoOrigin.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: Text(previewBytes == null ? 'Photographier le produit' : 'Reprendre une photo'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: photoState.isAnalysing ? null : () => _capture(PhotoOrigin.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choisir dans la galerie'),
              ),
              if (previewBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    previewBytes,
                    height: 220,
                    fit: BoxFit.contain,
                    semanticLabel: 'Photo du produit à identifier',
                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                  ),
                ),
              if (photoState.isAnalysing)
                const Row(
                  spacing: 12,
                  children: [
                    SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
                    Text('Analyse…'),
                  ],
                ),
              if (photoState.errorMessage != null) StatusBanner.error(photoState.errorMessage!),
              for (final degradedMessage in photoState.degradedMessages) StatusBanner.warning(degradedMessage),
              if (photoState.unavailableSourcesMessage != null)
                Text(photoState.unavailableSourcesMessage!, style: const TextStyle(color: KairosColors.secondaryText)),
              if (autoPickedProduct != null)
                _AutoPickNotice(productName: autoPickedProduct.name, onRejected: _rejectAutoPick)
              else if (photoState.showsNoRecognitionNotice)
                const StatusBanner.information('Aucun produit reconnu : cherchez-le ou créez-le ci-dessous.'),
              if (photoState.showsPicker)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ProductCandidatePicker(identifiedCandidates: photoState.candidates, onPicked: _pickProduct),
                  ),
                ),
            ],
          );
        },
      );
}

class _AutoPickNotice extends StatelessWidget {
  const _AutoPickNotice({required this.productName, required this.onRejected});

  final String productName;
  final VoidCallback onRejected;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
          decoration: BoxDecoration(
            color: KairosColors.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: KairosColors.success.withValues(alpha: 0.5)),
          ),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Icons.check_circle_outline, color: KairosColors.success, size: 20),
              Expanded(child: Text('Produit reconnu : $productName.')),
              TextButton(onPressed: onRejected, child: const Text('Ce n’est pas le bon')),
            ],
          ),
        ),
      );
}
