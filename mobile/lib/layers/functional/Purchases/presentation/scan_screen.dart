import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';
import 'package:kairos/layers/functional/Purchases/presentation/add_screen.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';
import 'package:kairos/layers/technical/Widgets/load_states.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, this.queryParameters = const {}});

  final Map<String, String> queryParameters;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.go(Uri(path: '/ajouter', queryParameters: {addTabQueryParameter: AddProductTab.barcode.queryValue}).toString());
      }
    });
  }

  @override
  Widget build(BuildContext context) => const KairosPage(title: 'Ajouter un achat', children: [LoadingIndicator()]);
}
