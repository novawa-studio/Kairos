import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Products/domain/catalogue_product.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/scan_identification_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/barcode_scanner_panel.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/product_candidate_picker.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class BarcodeTab extends StatelessWidget {
  const BarcodeTab({super.key, required this.isDisplayed, required this.photoRecognitionAvailable, required this.onFallbackChosen});

  final bool isDisplayed;
  final bool photoRecognitionAvailable;
  final ValueChanged<AddProductTab> onFallbackChosen;

  Future<void> _identify(BuildContext context, String rawCode) async {
    final purchaseFormCubit = context.read<PurchaseFormCubit>();
    final knownProduct = await context.read<ScanIdentificationCubit>().identify(rawCode);
    if (knownProduct != null) {
      purchaseFormCubit.addLine(knownProduct);
    }
  }

  Future<void> _pickProduct(BuildContext context, ProductReference product) async {
    final purchaseFormCubit = context.read<PurchaseFormCubit>();
    await context.read<ScanIdentificationCubit>().linkPendingBarcode(product);
    purchaseFormCubit.addLine(product);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ScanIdentificationCubit, ScanIdentificationState>(
        builder: (context, scanState) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (isDisplayed)
              BarcodeScannerPanel(
                photoRecognitionAvailable: photoRecognitionAvailable,
                onCodeSubmitted: (rawCode) => _identify(context, rawCode),
                onFallbackChosen: onFallbackChosen,
              ),
            if (scanState.isIdentifying) const LinearProgressIndicator(),
            if (scanState.errorMessage != null) StatusBanner.error(scanState.errorMessage!),
            if (scanState.noticeMessage != null) StatusBanner.success(scanState.noticeMessage!),
            if (scanState.isUnknownCode)
              const StatusBanner.information('Code inconnu : choisissez le produit ci-dessous, le code-barres lui sera associé.'),
            if (scanState.unavailableSourcesMessage != null)
              Text(scanState.unavailableSourcesMessage!, style: const TextStyle(color: KairosColors.secondaryText)),
            if (scanState.showsPicker)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ProductCandidatePicker(
                    key: ValueKey(scanState.pendingBarcode ?? 'identified-candidates'),
                    identifiedCandidates: scanState.identifiedCandidates,
                    pendingBarcode: scanState.pendingBarcode,
                    onPicked: (product) => _pickProduct(context, product),
                  ),
                ),
              ),
          ],
        ),
      );
}
