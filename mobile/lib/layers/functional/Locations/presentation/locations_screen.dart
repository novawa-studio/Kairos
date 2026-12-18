import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_screen.dart';

class LocationsScreen extends StatelessWidget {
  const LocationsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LabelledRowsScreen(
        endpoint: '/api/locations',
        textField: 'label',
        wording: LabelledRowsWording(title: 'Lieux de stockage', inputLabel: 'Nouveau lieu', emptyMessage: 'Aucun lieu pour le moment.'),
      );
}
