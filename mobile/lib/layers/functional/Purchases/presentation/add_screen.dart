import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kairos/layers/functional/Locations/data/locations_repository.dart';
import 'package:kairos/layers/functional/Persons/data/persons_repository.dart';
import 'package:kairos/layers/functional/Products/data/catalogue_repository.dart';
import 'package:kairos/layers/functional/Purchases/data/purchases_repository.dart';
import 'package:kairos/layers/functional/Purchases/data/scan_repository.dart';
import 'package:kairos/layers/functional/Purchases/domain/add_mode_tabs.dart';
import 'package:kairos/layers/functional/Purchases/presentation/add_page_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/capture_devices.dart';
import 'package:kairos/layers/functional/Purchases/presentation/purchase_form_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/scan_identification_cubit.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/barcode_tab.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/photo_capture_panel.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/product_candidate_picker.dart';
import 'package:kairos/layers/functional/Purchases/presentation/widgets/purchase_form_panel.dart';
import 'package:kairos/layers/technical/HttpAccess/kairos_api.dart';
import 'package:kairos/layers/technical/Theme/kairos_colors.dart';
import 'package:kairos/layers/technical/Widgets/kairos_page.dart';

const String addTabQueryParameter = 'onglet';

class AddScreen extends StatelessWidget {
  const AddScreen({super.key, this.queryParameters = const {}, this.captureDevices = const DeviceCaptureDevices()});

  final Map<String, String> queryParameters;
  final CaptureDevices captureDevices;

  @override
  Widget build(BuildContext context) {
    final api = context.read<KairosApi>();
    final purchasesRepository = PurchasesRepository(api);
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (context) => CatalogueRepository(api)),
        RepositoryProvider(create: (context) => ScanRepository(api)),
        RepositoryProvider<CaptureDevices>.value(value: captureDevices),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) =>
                AddPageCubit(purchasesRepository, requestedTab: AddProductTab.fromQueryValue(queryParameters[addTabQueryParameter]))..load(),
          ),
          BlocProvider(
            create: (context) => PurchaseFormCubit(
              purchasesRepository: purchasesRepository,
              locationsRepository: LocationsRepository(api),
              personsRepository: PersonsRepository(api),
            )..load(),
          ),
          BlocProvider(create: (context) => ScanIdentificationCubit(context.read<ScanRepository>())),
        ],
        child: _AddView(queryParameters: queryParameters),
      ),
    );
  }
}

class _AddView extends StatefulWidget {
  const _AddView({required this.queryParameters});

  final Map<String, String> queryParameters;

  @override
  State<_AddView> createState() => _AddViewState();
}

class _AddViewState extends State<_AddView> {
  @override
  void didUpdateWidget(covariant _AddView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final requestedTabValue = widget.queryParameters[addTabQueryParameter];
    if (requestedTabValue != oldWidget.queryParameters[addTabQueryParameter]) {
      context.read<AddPageCubit>().selectTab(AddProductTab.fromQueryValue(requestedTabValue));
    }
  }

  void _selectTab(AddProductTab tab) {
    FocusScope.of(context).unfocus();
    context.read<AddPageCubit>().selectTab(tab);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AddPageCubit, AddPageState>(
        builder: (context, pageState) {
          final displayedTab = pageState.displayedTab;
          return KairosPage(
            title: 'Ajouter un achat',
            children: [
              const Text(
                'Choisissez le type de produit, son extension si besoin, puis l’article.',
                style: TextStyle(color: KairosColors.secondaryText),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  SegmentedButton<AddProductTab>(
                    showSelectedIcon: false,
                    segments: [
                      for (final tab in pageState.availableTabs) ButtonSegment(value: tab, icon: Icon(_iconOf(tab)), label: Text(tab.label)),
                    ],
                    selected: {displayedTab},
                    onSelectionChanged: (selectedTabs) => _selectTab(selectedTabs.first),
                  ),
                  if (!pageState.isPhotoRecognitionAvailable)
                    const Text(
                      'Reconnaissance photo désactivée sur ce serveur : utilisez le code-barres ou le texte.',
                      style: TextStyle(color: KairosColors.secondaryText, fontSize: 12),
                    ),
                  Visibility(
                    visible: displayedTab == AddProductTab.barcode,
                    maintainState: true,
                    child: BarcodeTab(
                      isDisplayed: displayedTab == AddProductTab.barcode,
                      photoRecognitionAvailable: pageState.isPhotoRecognitionAvailable,
                      onFallbackChosen: _selectTab,
                    ),
                  ),
                  if (displayedTab == AddProductTab.photo) const PhotoCapturePanel(),
                  Visibility(
                    visible: displayedTab == AddProductTab.text,
                    maintainState: true,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: ProductCandidatePicker(onPicked: context.read<PurchaseFormCubit>().addLine),
                      ),
                    ),
                  ),
                ],
              ),
              const PurchaseFormPanel(),
            ],
          );
        },
      );
}

IconData _iconOf(AddProductTab tab) => switch (tab) {
      AddProductTab.barcode => Icons.qr_code_scanner,
      AddProductTab.photo => Icons.photo_camera,
      AddProductTab.text => Icons.text_fields,
    };
