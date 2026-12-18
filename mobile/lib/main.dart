import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kairos/layers/technical/AppShell/kairos_app.dart';
import 'package:kairos/layers/technical/AppShell/kairos_dependencies.dart';
import 'package:kairos/layers/technical/Theme/kairos_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR');
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(kairosSystemBars);
  runApp(KairosApp(dependencies: KairosDependencies.production()));
}
