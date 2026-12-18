import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/LabelledRows/labelled_rows_screen.dart';

class PersonsScreen extends StatelessWidget {
  const PersonsScreen({super.key});

  @override
  Widget build(BuildContext context) => const LabelledRowsScreen(
        endpoint: '/api/persons',
        textField: 'name',
        wording: LabelledRowsWording(title: 'Personnes', inputLabel: 'Nouvelle personne', emptyMessage: 'Aucune personne pour le moment.'),
      );
}
